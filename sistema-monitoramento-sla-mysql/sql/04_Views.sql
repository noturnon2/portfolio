#Consultas transformadas em Views para reuso e facilitar as consultas.

-- 1. View: Taxa de cumprimento de SLA por Prioridade e Sistema
CREATE OR REPLACE VIEW vw_cumprimento_sla AS
WITH metricas_resolucao AS (
    SELECT
        c.id_chamado,
        s.nome_sistema,
        p.prioridade,
        p.tempo_resolucao_max_horas AS sla_horas,
        ROUND((EXTRACT(EPOCH FROM (c.data_fechamento - c.data_abertura)) / 3600.0)::NUMERIC, 2) AS horas_reais,
        CASE
            WHEN EXTRACT(EPOCH FROM (c.data_fechamento - c.data_abertura)) / 60.0 <= (p.tempo_resolucao_max_horas * 60)
            THEN 1 ELSE 0
        END AS dentro_sla
    FROM chamados c
    INNER JOIN sistemas s ON c.id_sistema = s.id_sistema
    INNER JOIN politicas_sla p ON c.id_sla = p.id_sla
    WHERE c.status = 'Resolvido' AND c.data_fechamento IS NOT NULL
)
SELECT
    nome_sistema,
    prioridade,
    COUNT(*) AS total_resolvidos,
    SUM(dentro_sla) AS resolvidos_no_prazo,
    ROUND((SUM(dentro_sla)::NUMERIC / COUNT(*)) * 100, 1) AS percentual_sla,
    ROUND(AVG(horas_reais), 2) AS mttr_horas
FROM metricas_resolucao
GROUP BY nome_sistema, prioridade;

-- 2. View: Chamados em aberto com risco iminente de estouro de SLA
CREATE OR REPLACE VIEW vw_alertas_risco_sla AS
SELECT
    c.protocolo,
    s.nome_sistema,
    p.prioridade,
    e.nome_equipe,
    c.data_abertura,
    ROUND((EXTRACT(EPOCH FROM (NOW() - c.data_abertura)) / 3600.0)::NUMERIC, 1) AS horas_decorridas,
    p.tempo_resolucao_max_horas AS limite_sla_horas,
    ROUND((p.tempo_resolucao_max_horas - (EXTRACT(EPOCH FROM (NOW() - c.data_abertura)) / 3600.0))::NUMERIC, 1) AS horas_restantes
FROM chamados c
INNER JOIN sistemas s ON c.id_sistema = s.id_sistema
INNER JOIN politicas_sla p ON c.id_sla = p.id_sla
INNER JOIN equipes e ON c.id_equipe_atual = e.id_equipe
WHERE c.status IN ('Aberto', 'Em Atendimento')
  AND (p.tempo_resolucao_max_horas - (EXTRACT(EPOCH FROM (NOW() - c.data_abertura)) / 3600.0)) <= 2;

-- 3. View: Ranking de analistas por volume e eficiência
CREATE OR REPLACE VIEW vw_ranking_analistas AS
SELECT
    e.nome_equipe,
    a.nome AS analista,
    COUNT(c.id_chamado) AS chamados_resolvidos,
    ROUND(AVG((EXTRACT(EPOCH FROM (c.data_fechamento - c.data_abertura)) / 3600.0))::NUMERIC, 2) AS tempo_medio_horas,
    SUM(CASE WHEN c.reaberto = TRUE THEN 1 ELSE 0 END) AS total_reabertos,
    RANK() OVER (PARTITION BY e.id_equipe ORDER BY COUNT(c.id_chamado) DESC) AS ranking_equipe
FROM chamados c
INNER JOIN analistas a ON c.id_analista_responsavel = a.id_analista
INNER JOIN equipes e ON a.id_equipe = e.id_equipe
WHERE c.status = 'Resolvido'
GROUP BY e.id_equipe, e.nome_equipe, a.id_analista, a.nome;
