/* QUESTÃO 1 */

/* Contar o total de linhas - Ignore as linhas quebradas */
SELECT COUNT(*) AS total_linhas_validas
FROM vendas_raw
WHERE total IS NOT NULL;

/* Intervalo de dadas (mínima e minimo) */
SELECT
    MIN(sale_date) AS data_minima,
    MAX(sale_date) AS data_maxima
FROM vendas_raw
WHERE sale_date IS NOT NULL;


/* Contar o valor máx, min e médio da coluna total */
SELECT
    MAX(total) AS total_maximo,
    MIN(total) AS total_minimo,
    AVG(total) AS total_medio
FROM vendas_raw
WHERE total IS NOT NULL;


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



/* QUESTÃO 5 */


/* Etapa 1: Criar tabela de vendas + categoria de produtos  */
CREATE TABLE vendas_categorias AS
SELECT
    v.sale_id,
    v.customer_id,
    v.product_id,
    v.quantity,
    v.total,
    v.sale_date,
    p.product_category AS categoria
FROM vendas_clean v
LEFT JOIN produtos_clean p
    ON p.code = v.product_id;

SELECT * FROM vendas_categorias LIMIT 10;


/* Etapa 2: Criar tabela com metricas por cliente  */
CREATE TABLE metricas_clientes AS
SELECT
    customer_id,
    SUM(total) AS faturamento_total,
    COUNT(sale_id) AS frequencia,
    (SUM(total) * 1.0 / COUNT(sale_id)) AS ticket_medio,
    COUNT(DISTINCT categoria) AS diversidade_categorias
FROM vendas_categorias
GROUP BY customer_id;

SELECT * FROM metricas_clientes
ORDER BY ticket_medio DESC
LIMIT 20;



/* Etapa 3: Criar tabela com os 10 clientes elite  */
CREATE TABLE top_10_clientes_elite AS
SELECT
    customer_id,
    faturamento_total,
    frequencia,
    ticket_medio,
    diversidade_categorias
FROM metricas_clientes
WHERE diversidade_categorias >= 3
ORDER BY ticket_medio DESC, customer_id ASC
LIMIT 10;

SELECT * FROM top_10_clientes_elite;

/* Etapa 4: Qual categoria é mais consumida por esse grupo elite  */

CREATE TABLE categoria_mais_consumida_elite AS
SELECT
    vc.categoria,
    SUM(vc.quantity) AS total_itens
FROM vendas_categorias vc
INNER JOIN top_10_clientes_elite t10
    ON t10.customer_id = vc.customer_id
GROUP BY vc.categoria
ORDER BY total_itens DESC, vc.categoria ASC;

SELECT * FROM categoria_mais_consumida_elite LIMIT 10;


SELECT * 
FROM categoria_mais_consumida_elite
LIMIT 1;



/* QUESTÃO 6 */

/* ETAPA 1: Criar tabela de calendário */

CREATE TABLE calendario AS
WITH RECURSIVE datas(data) AS (
    SELECT MIN(sale_date) FROM vendas_clean
    UNION ALL
    SELECT DATE(data, '+1 day')
    FROM datas
    WHERE data < (SELECT MAX(sale_date) FROM vendas_clean)
)
SELECT 
    data,
    CASE STRFTIME('%w', data)
        WHEN '0' THEN 'Domingo'
        WHEN '1' THEN 'Segunda-feira'
        WHEN '2' THEN 'Terça-feira'
        WHEN '3' THEN 'Quarta-feira'
        WHEN '4' THEN 'Quinta-feira'
        WHEN '5' THEN 'Sexta-feira'
        WHEN '6' THEN 'Sábado'
    END AS dia_semana
FROM datas;

SELECT * FROM calendario LIMIT 10;


/* ETAPA 2: Vendas por dia */

CREATE TABLE vendas_por_dia AS
SELECT
    sale_date,
    SUM(total) AS total_dia
FROM vendas_clean
GROUP BY sale_date;

SELECT * FROM vendas_por_dia LIMIT 10;


/* ETAPA 3: Juntar calendário + vendas */

CREATE TABLE calendario_vendas AS
SELECT
    c.data,
    c.dia_semana,
    COALESCE(v.total_dia, 0) AS total_dia
FROM calendario c
LEFT JOIN vendas_por_dia v
    ON c.data = v.sale_date;

SELECT * FROM calendario_vendas
WHERE total_dia = 0
LIMIT 10;


/* ETAPA 4: Média por dia da semana */

SELECT
    dia_semana,
    ROUND(AVG(total_dia), 2) AS media_vendas
FROM calendario_vendas
GROUP BY dia_semana
ORDER BY media_vendas ASC; /* LIMIT 1; */




