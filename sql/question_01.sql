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
