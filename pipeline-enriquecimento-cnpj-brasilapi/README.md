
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
├── src/
│   └── pipeline_cnpj.py               # Script de validação, consumo da API e geração de carga
├── requirements.txt
└── README.md
```

---

## 👤 Autor

**[Luiz Marques]**  
Graduado em Ciência da Computação | Pós-graduado em Dados  
[LinkedIn](https://linkedin.com) • [GitHub](https://github.com)
