import pandas as pd

# Carregamento dos dados limpos
clientes = pd.read_csv("datasets/clean/clientes_clean.csv")
produtos = pd.read_csv("datasets/clean/produtos_clean.csv")
custos = pd.read_csv("datasets/clean/custos_clean.csv")
vendas = pd.read_csv("datasets/clean/vendas_clean.csv")

# Transformação de datas
vendas["sale_date"] = pd.to_datetime(vendas["sale_date"])
custos["start_date"] = pd.to_datetime(custos["start_date"])


# Questão 4 - Dados Públicos

# vendas está em BRL, custos está em USD. Para comparar os dois, precisamos converter os custos para BRL usando a taxa de câmbio histórica.

# Câmbio USD/BRL - Banco Central do Brasil
data_min = vendas["sale_date"].min()
data_max = vendas["sale_date"].max()

inicio_periodo = (data_min - pd.Timedelta(days=10)).strftime("%m-%d-%Y")
fim_periodo = data_max.strftime("%m-%d-%Y")

url_cambio = (
    "https://olinda.bcb.gov.br/olinda/servico/PTAX/versao/v1/odata/"
    "CotacaoDolarPeriodo(dataInicial=@dataInicial,dataFinalCotacao=@dataFinalCotacao)?"
    f"@dataInicial='{inicio_periodo}'&@dataFinalCotacao='{fim_periodo}'"
    "&$top=10000&$format=json"
)
cambio = pd.read_json(url_cambio) # ler o JSON da API
cambio = pd.json_normalize(cambio["value"]) # transformar a lista de cotações em tabela

# Colunas em cambio são: ['cotacaoCompra', 'cotacaoVenda', 'dataHoraCotacao']

# vamos agrupar as cotações por data e pegar a média da cotação de venda de cada dia
cambio["data"] = pd.to_datetime(cambio["dataHoraCotacao"]).dt.normalize() # extrair só a data, sem hora
cambio["cotacaoVenda"] = cambio["cotacaoVenda"].astype(float) # garantir que é numérico
cambio = (
    cambio.groupby("data", as_index=False)["cotacaoVenda"] # agrupar por data. O index não é mais a data, mas um número sequencial. A coluna "data" continua existindo.
    .mean()
)

# Vamos salvar cambio diario para usar no SQL.  
cambio_diario = cambio.copy()
cambio_diario = cambio_diario.rename(columns={"cotacaoVenda": "cotacao_venda"})  
cambio_diario["data"] = cambio_diario["data"].dt.strftime("%Y-%m-%d")
cambio_diario.to_csv("datasets/clean/cambio_diario.csv", index=False)

print(cambio_diario.head())


# Agora vamos juntar as vendas com as cotações para converter os custos de USD para BRL. 

# Vamos ordenar as tabelas por data
vendas = vendas.sort_values("sale_date").reset_index(drop=True)
cambio = cambio.sort_values("data").reset_index(drop=True)

# Precisamos associar cada venda com a cotação do dia da venda. Se não houver cotação para aquele dia (ex: feriado), podemos usar a cotação do dia anterior mais próximo. Para isso, vamos usar a função merge_asof do pandas, que faz um merge "aproximado" baseado em datas.
vendas = pd.merge_asof(
    vendas,
    cambio,
    left_on="sale_date",
    right_on="data",
    direction="backward", # pegar a cotação do dia anterior mais próximo
)

# Agora temos a cotação de venda (cotacaoVenda) associada a cada venda. Podemos usar essa cotação para converter os custos de USD para BRL. Para isso, vamos fazer um merge entre vendas e custos usando as colunas "product_id" e "sale_date" (ou "start_date" em custos). Depois, vamos calcular o custo em BRL multiplicando o custo em USD pela cotação de venda.

# Primeiro, vamos ordenar as tabelas por data para garantir que o merge_asof funcione corretamente
vendas = vendas.sort_values(["sale_date", "product_id"]).reset_index(drop=True)
custos = custos.sort_values(["start_date", "product_id"]).reset_index(drop=True)

# Agora vamos fazer o merge_asof entre vendas e custos
# A tabela vendas_custos terá as seguintes colunas: ['sale_id', 'customer_id', 'product_id', 'quantity', 'total', 'sale_date', 'data', 'cotacaoVenda', 'product_name', 'product_category', 'start_date', 'usd_price']
vendas_custos = pd.merge_asof(
    vendas,
    custos,
    left_on="sale_date",
    right_on="start_date",
    by="product_id", # garantir que o merge seja feito por produto
    direction="backward", # pegar o custo do dia anterior mais próximo
)

# Agora podemos calcular o custo unitário do produto em BRL
vendas_custos["custo_unitario_brl"] = vendas_custos["usd_price"] * vendas_custos["cotacaoVenda"]

# Calcular o custo total da venda em BRL
vendas_custos["custo_total_brl"] = vendas_custos["custo_unitario_brl"] * vendas_custos["quantity"]

# calcular o prejuízo da transação: se o custo total for maior que o total da venda, então temos prejuízo. O prejuízo é a diferença entre o custo total e o total da venda.
vendas_custos["prejuizo_transacao"] = (vendas_custos["custo_total_brl"] - vendas_custos["total"]).clip(lower=0)  # se a diferença for negativa, consideramos 0, pois não houve prejuízo


# Agora vamos analisar o prejuizo por produto.

# Agrupar por produto e somar o prejuízo total de cada produto
resumo_produtos = (
    vendas_custos
    .groupby("product_id", as_index=False)
    .agg(
        receita_total_brl=("total", "sum"),
        prejuizo_total_brl=("prejuizo_transacao", "sum")
    )
)

# Vamos trazer o nome do produto para facilitar a análise
resumo_produtos = resumo_produtos.merge(
    produtos[["code", "name"]],
    left_on="product_id",
    right_on="code",
    how="left"
).drop(columns="code")

# calcular o percentual de prejuízo em relação à receita total
resumo_produtos["percentual_prejuizo"] = (resumo_produtos["prejuizo_total_brl"] / resumo_produtos["receita_total_brl"]) * 100

# Maior prejuizo absoluto
produto_mais_prejuizo = resumo_produtos.loc[resumo_produtos["prejuizo_total_brl"].idxmax()]

# Maior percentual de prejuízo
produto_mais_percentual_prejuizo = resumo_produtos.loc[resumo_produtos["percentual_prejuizo"].idxmax()]

# Verificar se é o mesmo produto com maior prejuízo absoluto e maior percentual de prejuízo
mesmo_produto = (
    produto_mais_prejuizo["product_id"] == produto_mais_percentual_prejuizo["product_id"]
)

print(vendas_custos[["cotacaoVenda", "usd_price"]].isna().sum())

print("Produto com maior prejuízo absoluto:")
print(produto_mais_prejuizo)

print("\nProduto com maior percentual de perda:")
print(produto_mais_percentual_prejuizo)

print("\nÉ o mesmo produto?")
print("Sim" if mesmo_produto else "Não")