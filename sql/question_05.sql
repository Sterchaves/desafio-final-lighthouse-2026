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
