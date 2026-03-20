import pandas as pd
import json

clientes = pd.read_json('datasets/raw/clientes.json')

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

