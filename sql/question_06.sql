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


