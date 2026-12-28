# Views PostgreSQL --- Monitoramento e Análise de Integrações API

Este documento reúne quatro views PostgreSQL para análise de integrações
de API, acompanhamento de empresas e quadro societário, rastreabilidade
de falhas e indicadores de sucesso.

## Pré-requisitos

As consultas consideram a existência das seguintes tabelas e colunas:

-   `logs_integracao_api`
    -   `resultado`
    -   `tempo_resposta_ms`
    -   `cnpj_consultado`
    -   `status_http`
    -   `mensagem_detalhe`
    -   `data_execucao`
-   `empresas_enriquecidas`
    -   `cnpj`
    -   `razao_social`
    -   `uf`
    -   `situacao_cadastral`
    -   `capital_social`
-   `socios_empresas`
    -   `id_socio`
    -   `cnpj_empresa`
------------------------------------------------------------------------

## 1. Auditoria de saúde da integração

**View:** `vw_auditoria_saude_integracao`

Resume as requisições por resultado, mostrando volume, latência média e
maior latência registrada.

``` sql
CREATE OR REPLACE VIEW vw_auditoria_saude_integracao AS
SELECT
    resultado,
    COUNT(*) AS total_requisicoes,
    ROUND(AVG(tempo_resposta_ms), 0) AS latencia_media_ms,
    MAX(tempo_resposta_ms) AS latencia_maxima_ms
FROM logs_integracao_api
GROUP BY resultado;
```

### Consulta

``` sql
SELECT *
FROM vw_auditoria_saude_integracao
ORDER BY total_requisicoes DESC;
```

------------------------------------------------------------------------

## 2. Relatório de empresas e quadro societário

**View:** `vw_empresas_quadro_societario`

Consolida os dados cadastrais das empresas com a quantidade de sócios
relacionados. O `LEFT JOIN` mantém empresas mesmo quando não há sócios
cadastrados.

``` sql
CREATE OR REPLACE VIEW vw_empresas_quadro_societario AS
SELECT
    e.cnpj,
    e.razao_social,
    e.uf,
    e.situacao_cadastral,
    e.capital_social,
    COUNT(s.id_socio) AS total_socios
FROM empresas_enriquecidas e
LEFT JOIN socios_empresas s
    ON e.cnpj = s.cnpj_empresa
GROUP BY
    e.cnpj,
    e.razao_social,
    e.uf,
    e.situacao_cadastral,
    e.capital_social;
```

### Consulta

``` sql
SELECT *
FROM vw_empresas_quadro_societario
ORDER BY capital_social DESC;
```

------------------------------------------------------------------------

## 3. Rastreabilidade de falhas e CNPJs reprovados

**View:** `vw_rastreabilidade_falhas_integracao`

Retorna os registros cuja integração não teve resultado `SUCESSO`,
incluindo dados para investigação e rastreabilidade.

``` sql
CREATE OR REPLACE VIEW vw_rastreabilidade_falhas_integracao AS
SELECT
    cnpj_consultado,
    status_http,
    resultado,
    mensagem_detalhe,
    data_execucao
FROM logs_integracao_api
WHERE resultado <> 'SUCESSO';
```

### Consulta

``` sql
SELECT *
FROM vw_rastreabilidade_falhas_integracao
ORDER BY data_execucao DESC;
```

> Observação: na condição original (`resultado <> 'SUCESSO'`), valores
> `NULL` não são retornados. Se também quiser incluir resultados nulos,
> altere o filtro para
> `WHERE resultado <> 'SUCESSO' OR resultado IS NULL`.

------------------------------------------------------------------------

## 4. Taxa de sucesso das integrações

**View:** `vw_taxa_sucesso_integracao`

Apresenta indicadores gerais da integração: total de requisições,
sucessos, falhas, percentuais de sucesso e falha, latência média e data
da última execução.

Nesta versão, resultados nulos são contabilizados como falha. O cálculo
usa `NULLIF` para evitar divisão por zero quando a tabela estiver vazia.

``` sql
CREATE OR REPLACE VIEW vw_taxa_sucesso_integracao AS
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
```

### Consulta

``` sql
SELECT *
FROM vw_taxa_sucesso_integracao;
```

------------------------------------------------------------------------

## 5. Verificar as views criadas

A consulta abaixo verifica se as quatro views estão presentes no schema
`public`.

``` sql
SELECT table_name
FROM information_schema.views
WHERE table_schema = 'public'
  AND table_name IN (
      'vw_auditoria_saude_integracao',
      'vw_empresas_quadro_societario',
      'vw_rastreabilidade_falhas_integracao',
      'vw_taxa_sucesso_integracao'
  )
ORDER BY table_name;
```

------------------------------------------------------------------------

## 6. Resumo das views e aplicações

  ----------------------------------------------------------------------------------------
  View                                     Finalidade              Possíveis
                                                                   indicadores/uso
  ---------------------------------------- ----------------------- -----------------------
  `vw_auditoria_saude_integracao`          Auditoria por resultado Volume de requisições e
                                                                   latência

  `vw_empresas_quadro_societario`          Consolidação cadastral  Empresas e quantidade
                                                                   de sócios

  `vw_rastreabilidade_falhas_integracao`   Investigação de falhas  Erros, status HTTP e
                                                                   CNPJs consultados
                                                                   
   `vw_taxa_sucesso_integracao`             Indicadores gerais da   Taxas de sucesso/falha
                                           API                     e latência média
                                           
   ----------------------------------------------------------------------------------------

## 7. Integração com Power BI

As views podem servir como camada de consulta para um dashboard no Power
BI:

-   **Saúde da API:** requisições por resultado, latência média e
    máxima.
-   **Cadastro de empresas:** distribuição por UF, situação cadastral e
    quantidade de sócios.
-   **Monitoramento de falhas:** registros de erro, mensagens e status
    HTTP.
-   **Indicadores gerais:** taxa de sucesso, taxa de falha, volume total
    e latência média.

### Evolução recomendada

Para acompanhar tendências, uma próxima evolução seria criar uma view
temporal, agrupando as requisições por dia ou hora. Isso permitiria
observar a variação da taxa de sucesso e da latência ao longo do tempo.

------------------------------------------------------------------------

## Observações técnicas

1.  Uma `VIEW` comum não armazena os resultados: o PostgreSQL executa
    sua consulta quando a view é acessada.
2.  `CREATE OR REPLACE VIEW` cria a view ou atualiza sua definição,
    respeitando as regras de compatibilidade de colunas do PostgreSQL.
3.  A ordenação foi deixada nas consultas de consumo, e não dentro das
    definições das views.
4.  A taxa de sucesso representa a proporção de registros com
    `resultado = 'SUCESSO'` sobre o total de registros da tabela. Ela
    não é, por si só, uma medida formal de disponibilidade/SLA.
5.  Os exemplos de resultados numéricos devem ser tratados como
    ilustrativos; os valores reais dependem dos dados existentes.
