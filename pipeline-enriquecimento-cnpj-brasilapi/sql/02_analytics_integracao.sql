-- 1. Auditoria de Saúde da Integração (Visão de Análise de Sistemas)
SELECT
    resultado,
    COUNT(*) AS total_requisicoes,
    ROUND(AVG(tempo_resposta_ms), 0) AS latencia_media_ms,
    MAX(tempo_resposta_ms) AS latencia_maxima_ms
FROM logs_integracao_api
GROUP BY resultado
ORDER BY total_requisicoes DESC;

-- 2. Relatório Consolidado de Empresas e Quadro Societário (JOIN 1:N)
SELECT
    e.cnpj,
    e.razao_social,
    e.uf,
    e.situacao_cadastral,
    e.capital_social,
    COUNT(s.id_socio) AS total_socios
FROM empresas_enriquecidas e
LEFT JOIN socios_empresas s ON e.cnpj = s.cnpj_empresa
GROUP BY e.cnpj, e.razao_social, e.uf, e.situacao_cadastral, e.capital_social
ORDER BY e.capital_social DESC;

-- 3. Rastreabilidade de Falhas e CNPJs Reprovados na Validação Local
SELECT
    cnpj_consultado,
    status_http,
    resultado,
    mensagem_detalhe,
    data_execucao
FROM logs_integracao_api
WHERE resultado <> 'SUCESSO'
ORDER BY data_execucao DESC;

-- 4. Taxa de sucesso das integrações
SELECT
    COUNT(*) AS total_requisicoes,

    COUNT(*) FILTER (
        WHERE resultado = 'SUCESSO'
    ) AS requisicoes_sucesso,

    COUNT(*) FILTER (
        WHERE resultado <> 'SUCESSO'
           OR resultado IS NULL
    ) AS requisicoes_falha,

    ROUND(
        COUNT(*) FILTER (
            WHERE resultado = 'SUCESSO'
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS taxa_sucesso_percentual,

    ROUND(
        COUNT(*) FILTER (
            WHERE resultado <> 'SUCESSO'
               OR resultado IS NULL
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS taxa_falha_percentual,

    ROUND(AVG(tempo_resposta_ms), 2)
        AS latencia_media_ms,

    MAX(data_execucao) AS ultima_execucao

FROM logs_integracao_api;
