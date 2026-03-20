import pandas as pd

produtos = pd.read_csv('datasets/raw/produtos.csv')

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

# Quantas duplicatas foram removidas da tabela de produtos?
print(duplicatas_removidas)