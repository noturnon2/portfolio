
# 🔄 Pipeline de Enriquecimento Cadastral e Auditoria via API (CNPJ)

Projeto de **Análise de Sistemas** e **Engenharia/Análise de Dados** que simula a integração entre sistemas corporativos (ERP/CRM) e uma API externa ([BrasilAPI](https://brasilapi.com.br)) para validação, enriquecimento cadastral e auditoria de requisições.

---

## 🎯 Problema de Negócio e Solução

Cadastros manuais de clientes e fornecedores frequentemente geram inconsistências (CNPJs inválidos, razão social desatualizada ou empresas baixadas na Receita Federal).

Este pipeline automatiza o saneamento cadastral por meio de:
1. **Validação Preventiva (Módulo 11):** verifica dígitos verificadores localmente antes de consumir a API externa, economizando requisições e evitando falhas desnecessárias.
2. **Integração Resiliente (Python + REST):** consome endpoints JSON, controla *rate limit*, trata exceções HTTP (`404`, `429`, *timeouts*) e registra telemetria de latência.
3. **Normalização Relacional (PostgreSQL / Supabase):** desmembra objetos aninhados (Quadro de Sócios e Administradores - QSA) em tabelas normalizadas (`1:N`) com trilha de auditoria (`logs_integracao_api`).

---

## 🏗️ Modelagem de Dados (DER)

```mermaid
erDiagram
    EMPRESAS_ENRIQUECIDAS ||--o{ SOCIOS_EMPRESAS : possui_qsa

    EMPRESAS_ENRIQUECIDAS {
        varchar cnpj PK
        varchar razao_social
        varchar nome_fantasia
        varchar situacao_cadastral
        date data_inicio_atividade
        int cnae_fiscal
        varchar cnae_fiscal_descricao
        varchar porte
        varchar natureza_juridica
        numeric capital_social
        char uf
        varchar municipio
        varchar cep
        varchar logradouro
        timestamp ultima_atualizacao
    }

    SOCIOS_EMPRESAS {
        int id_socio PK
        varchar cnpj_empresa FK
        varchar nome_socio
        varchar qualificacao_socio
        date data_entrada_sociedade
        varchar faixa_etaria
    }

    LOGS_INTEGRACAO_API {
        int id_log PK
        varchar cnpj_consultado
        int status_http
        varchar resultado
        varchar mensagem_detalhe
        int tempo_resposta_ms
        timestamp data_execucao
    }
```

---

## 🛠️ Tecnologias Utilizadas

* **Linguagem & ETL:** Python (`requests`, `csv`, `re`)
* **Banco de Dados:** PostgreSQL (Supabase)
* **Integração:** REST API / JSON (BrasilAPI)
* **Análise & Auditoria:** SQL

---

## 📂 Estrutura do Repositório

```text
├── data/
│   └── entrada_cnpjs.csv              # Massa de entrada (CNPJs válidos e inválidos para teste)
├── sql/
│   ├── 01_schema_postgres.sql         # DDL das tabelas de empresas, sócios e logs
│   └── 02_analytics_integracao.sql    # Consultas de auditoria de API e cruzamento QSA
│   ├── views_postgresql_integracao_api.md  # Descreve a criação de Views para facilitar as consultas ao banco
│
├── src/
│   └── pipeline_cnpj.ipynb               # Script de validação, consumo da API e geração de carga
├── requirements.txt
└── README.md
```

---

## 📊 Evidências de Funcionamento e Views Analíticas

Para facilitar o consumo por ferramentas de BI ou equipes de sustentação, foram criadas **Views** no PostgreSQL (Supabase) consolidando a saúde da integração e o cruzamento cadastral:

### 1. Indicadores Gerais da Integração (`vw_taxa_sucesso_integracao`)
Monitora o volume total processado, taxas percentuais de sucesso/falha e latência média da API externa (71,43% de sucesso e 28,57% barrados na validação local, com latência média de 206,86 ms).

![Taxa de Sucesso da Integração](docs/vw_taxa_sucesso_integracao.png)

### 2. Auditoria de Saúde e Latência (`vw_auditoria_saude_integracao`)
Agrupa os resultados por status de processamento, evidenciando que CNPJs inválidos têm latência `0 ms` por serem bloqueados antes do consumo de rede.

![Auditoria de Saúde da Integração](docs/vw_auditoria_saude_integracao.png)

### 3. Rastreabilidade de Falhas e Validação Preventiva
Consulta direta na tabela `logs_integracao_api` exibindo o motivo exato das rejeições (falha nos dígitos verificadores pelo algoritmo Módulo 11).

![Rastreabilidade de Falhas](docs/rastreabilidade_falhas_sql.png)

### 4. Consolidação de Empresas e Quadro Societário (`vw_empresas_quadro_societario`)
Cruzamento relacional (`LEFT JOIN` 1:N) entre os dados cadastrais das empresas e a contagem de sócios/administradores extraídos do JSON da BrasilAPI.

![Empresas e Quadro Societário](docs/vw_empresas_quadro_societario.png)

---

## 👤 Autor

**[Luiz Marques]**  
Graduado em Ciência da Computação | Pós-graduado em Dados  
[LinkedIn](https://linkedin.com/luizcardineli) • [GitHub](https://github.com/noturnon2)
