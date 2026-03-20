import pandas as pd

custos = pd.read_json("datasets/raw/custos.json")

custos = custos.explode("historic_data")

custos["start_date"] = custos["historic_data"].str["start_date"]
custos["start_date"] = pd.to_datetime(custos["start_date"], format="%d/%m/%Y")

custos["usd_price"] = custos["historic_data"].str["usd_price"]

custos = custos.drop(columns=["historic_data"])

custos = custos.sort_values(by=["product_id", "start_date"]).reset_index(drop=True)

custos["category"] = custos["category"].str.lower().str.strip()

custos.to_csv("datasets/clean/custos_clean.csv", index=False)

# Quantas entradas de importação o CSV recebeu ao todo após a normalização?
print(len(custos))