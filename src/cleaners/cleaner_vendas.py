import pandas as pd
import json

vendas = pd.read_csv('datasets/raw/vendas.csv')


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
