import pandas as pd
import json

clientes = pd.read_json('datasets/raw/clientes.json')
produtos = pd.read_csv('datasets/raw/produtos.csv')
custos = pd.read_json('datasets/raw/custos.json')
vendas = pd.read_csv('datasets/raw/vendas.csv')


# Limpeza da tabela de clientes
# Colunas da Nova Tabela ["full_name", "email", "cidade", "estado"]
clientes['email'] = clientes['email'].str.replace('#', '@')

def separar_cidade_estado(location):
    for separador in ['-', '/', ',']:
        if separador in location:
            a, b = location.split(separador)
            a = a.strip()
            b = b.strip()

            if len(a) == 2: # Estado
                return b, a
            else: # Cidade
                return a, b          
    return None, None

clientes["cidade_estado"] = clientes["location"].apply(separar_cidade_estado)
clientes["cidade"] = clientes["cidade_estado"].str[0]
clientes["estado"] = clientes["cidade_estado"].str[1]

clientes = clientes.rename(columns={
    "full_name": "name"
})

clientes_clean = clientes[["name", "email", "cidade", "estado"]]


# Limpeza da tabela de produtos
# Colunas da Nova Tabela ["code", "name", "price", "actual_category"]

produtos["price"] = (
    produtos["price"]
    .str.replace("R$", "")
    .str.strip()
    .astype(float))

produtos["actual_category"] = produtos["actual_category"].str.replace(" ", "").str.lower()

def padronizar_categoria(categoria):
    if "eletr" in categoria:
        return "eletrônicos"
    elif "prop" in categoria:
        return "propulsão"
    elif "ancor" in categoria or "encor" in categoria:
        return "ancoragem"
    else:
        return categoria

produtos["actual_category"] = produtos["actual_category"].apply(padronizar_categoria)

duplicatas_removidas = produtos.duplicated().sum()
produtos = produtos.drop_duplicates()

produtos = produtos.rename(columns={
    "actual_category": "product_category"
})

produtos_clean = produtos[["code", "name", "price", "product_category"]]


# Limpeza da tabela de custos
# Colunas da Nova Tabela ['product_id', 'product_name', 'category', 'start_date', 'usd_price']

custos = custos.explode("historic_data")
custos["start_date"] = custos["historic_data"].str["start_date"]
custos["start_date"] = pd.to_datetime(custos["start_date"], format="%d/%m/%Y")
custos["usd_price"] = custos["historic_data"].str["usd_price"]
custos = custos.drop(columns=["historic_data"])
custos = custos.sort_values(by=["product_id", "start_date"]).reset_index(drop=True)

custos["category"] = custos["category"].str.lower().str.strip()

custos = custos.rename(columns={
    "category": "product_category"
})

print(len(custos))


# Limpeza da tabela de vendas
# Colunas da Nova Tabela ['sale_id', 'product_id', 'customer_id', 'quantity', 'total', 'sale_date']

vendas["sale_date"] = pd.to_datetime(vendas["sale_date"], format="mixed", dayfirst=True)

vendas = vendas.rename(columns={
    "id": "sale_id",
    "id_product": "product_id",
    "id_client": "customer_id",
    "qtd": "quantity"
})

vendas_clean = vendas[["sale_id", "customer_id", "product_id", "quantity", "total", "sale_date"]]


# Salvando os arquivos limpos
clientes_clean.to_csv("datasets/clean/clientes_clean.csv", index=False)
produtos_clean.to_csv("datasets/clean/produtos_clean.csv", index=False)
custos.to_csv("datasets/clean/custos_clean.csv", index=False)
vendas_clean.to_csv("datasets/clean/vendas_clean.csv", index=False)

