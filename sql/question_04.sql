/* QUESTÃO 4 */

/* Vamos juntar as tabelas de vendas e cambio em uma só. Pegue a data do cambio mais recente até a data da venda. Depois vamos pegar o custo valido do produto (em BRL) de acordo com a data da venda */

CREATE TABLE vendas_cambio AS
SELECT
    v.sale_id,
    v.customer_id,
    v.product_id,
    v.quantity,
    v.total,
    v.sale_date,
    c.data AS data_cambio,
    c.cotacao_venda
FROM vendas_clean v
LEFT JOIN cambio_diario c
    ON c.data = (
        SELECT MAX(c2.data)
        FROM cambio_diario c2
        WHERE c2.data <= v.sale_date
    );

SELECT * FROM vendas_cambio LIMIT 10;


/* Vamos criar a tabela com os custos histórico em USD */

CREATE TABLE vendas_custos AS
SELECT
    vc.*,
    cu.start_date,
    cu.usd_price
FROM vendas_cambio vc
LEFT JOIN custos_clean cu
    ON cu.product_id = vc.product_id
   AND cu.start_date = (
        SELECT MAX(cu2.start_date)
        FROM custos_clean cu2
        WHERE cu2.product_id = vc.product_id
          AND cu2.start_date <= vc.sale_date
   );

SELECT * FROM vendas_custos LIMIT 10;


/* Vamos converter o dolar em BRL, calcular o custo total e prejuizo */

CREATE TABLE vendas_custos_calc AS
SELECT
    *,
    usd_price * cotacao_venda AS custo_unitario_brl,
    usd_price * cotacao_venda * quantity AS custo_total_brl,
    CASE
        WHEN (usd_price * cotacao_venda * quantity) > total
        THEN (usd_price * cotacao_venda * quantity) - total
        ELSE 0
    END AS prejuizo_transacao
FROM vendas_custos;

SELECT * FROM vendas_custos_calc LIMIT 10;


/* Receita total, prejuizo total e percentual de prejuizo */
SELECT
    product_id,
    SUM(total) AS receita_total_brl,
    SUM(prejuizo_transacao) AS prejuizo_total_brl,
    (SUM(prejuizo_transacao) / SUM(total)) * 100 AS percentual_prejuizo
FROM vendas_custos_calc
GROUP BY product_id
ORDER BY prejuizo_total_brl DESC;


/* Qual produto teve maior prejuizo total */
SELECT *
FROM (
    SELECT
        product_id,
        SUM(total) AS receita_total_brl,
        SUM(prejuizo_transacao) AS prejuizo_total_brl,
        (SUM(prejuizo_transacao) * 1.0 / SUM(total)) * 100 AS percentual_prejuizo
    FROM vendas_custos_calc
    GROUP BY product_id
)
ORDER BY prejuizo_total_brl DESC
LIMIT 1;


/* Qual produto teve maior percentual de prejuizo */

SELECT *
FROM (
    SELECT
        product_id,
        SUM(total) AS receita_total_brl,
        SUM(prejuizo_transacao) AS prejuizo_total_brl,
        (SUM(prejuizo_transacao) * 1.0 / SUM(total)) * 100 AS percentual_prejuizo
    FROM vendas_custos_calc
    GROUP BY product_id
)
ORDER BY percentual_prejuizo DESC
LIMIT 1;
