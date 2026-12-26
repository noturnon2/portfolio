# 📊 Sistema de Monitoramento de SLA e Sustentação de Chamados

Projeto prático de **Análise de Sistemas** e **Análise de Dados** focado na modelagem relacional, rastreabilidade operacional (auditoria de escalonamento) e monitoramento de indicadores de nível de serviço (SLA) em ambientes de sustentação de TI.

---

## 🎯 Contexto e Problema de Negócio

Em operações de sustentação e suporte técnico (N1, N2 e N3), a falta de visibilidade sobre o ciclo de vida dos chamados gera gargalos entre equipes, estouros de SLA em sistemas críticos e dificuldade para identificar causas raízes de reaberturas.

Este projeto resolve esse cenário por meio de:
1. **Modelagem Relacional Normalizada (PostgreSQL):** estruturação de regras de SLA por criticidade, catálogos de sistemas, equipes, analistas e trilha de auditoria (`historico_chamados`).
2. **Simulação Realista de Operação (Python):** geração de massa de dados com 2.000 tickets distribuídos em 90 dias, contemplando escalonamentos entre níveis de suporte, atrasos na primeira resposta, estouros de resolução e reaberturas.
3. **Consultas Analíticas e Views Operacionais (SQL):** extração de KPIs de cumprimento de SLA, MTTR (*Mean Time to Resolution*), alertas de tickets em aberto próximos do vencimento e ranking de eficiência por analista.

---

## 🏗️ Arquitetura e Modelagem de Dados (DER)

O banco de dados foi implantado em **PostgreSQL (Supabase)** seguindo a 3ª Forma Normal (3FN) para garantir integridade referencial e rastreabilidade completa de cada movimentação de ticket.

```mermaid
erDiagram
    EQUIPES ||--o{ ANALISTAS : possui
    EQUIPES ||--o{ CHAMADOS : atende
    SISTEMAS ||--o{ CHAMADOS : origina
    POLITICAS_SLA ||--o{ CHAMADOS : define_prazo
    ANALISTAS ||--o{ CHAMADOS : responsavel
    CHAMADOS ||--o{ HISTORICO_CHAMADOS : registra_eventos

    EQUIPES {
        int id_equipe PK
        varchar nome_equipe
        varchar nivel_suporte
    }

    ANALISTAS {
        int id_analista PK
        varchar nome
        varchar email
        int id_equipe FK
        boolean ativo
    }

    POLITICAS_SLA {
        int id_sla PK
        varchar prioridade
        int tempo_primeira_resposta_min
        int tempo_resolucao_max_horas
    }

    SISTEMAS {
        int id_sistema PK
        varchar nome_sistema
        varchar criticidade_negocio
    }

    CHAMADOS {
        int id_chamado PK
        varchar protocolo
        varchar titulo
        varchar tipo_ticket
        varchar status
        int id_sistema FK
        int id_sla FK
        int id_equipe_atual FK
        int id_analista_responsavel FK
        timestamp data_abertura
        timestamp data_primeira_resposta
        timestamp data_fechamento
        boolean reaberto
    }

    HISTORICO_CHAMADOS {
        int id_historico PK
        int id_chamado FK
        int id_equipe_origem FK
        int id_equipe_destino FK
        varchar status_anterior
        varchar status_novo
        timestamp data_evento
        varchar observacao
    }
```

---

## ⚙️ Regras de Negócio Implementadas

* **Políticas de SLA por Criticidade:**
  * **Crítica:** 1ª resposta em até 15 min | Resolução em até 4h.
  * **Alta:** 1ª resposta em até 30 min | Resolução em até 8h.
  * **Média:** 1ª resposta em até 2h | Resolução em até 24h.
  * **Baixa:** 1ª resposta em até 4h | Resolução em até 72h.
* **Fluxo de Atendimento e Escalonamento:** Todo chamado inicia no N1 (*Service Desk*). Incidentes de maior complexidade são escalonados para equipes especializadas (N2/N3), gerando registros imutáveis na tabela `historico_chamados`.
* **Controle de Qualidade:** Chamados encerrados que retornam para atendimento têm a flag `reaberto = TRUE` ativada e o evento auditado no histórico.

---

## 🛠️ Tecnologias Utilizadas

* **Banco de Dados:** PostgreSQL (hospedado em nuvem via Supabase)
* **Linguagem de Análise:** SQL (CTEs, Window Functions, Agregações Condicionais, Views)
* **Geração de Dados / ETL:** Python (`csv`, `datetime`, `random`)

---

## 📂 Estrutura do Repositório

```text
├── Docs/
│   └── Vários                    # Documentos e imagens de evidências de uso do sistema. 
├── scripts/
│   └── Chamados_Faker.ipynb      # Gerador da massa de 2.000 chamados e histórico em CSV via Google Colab usando a biblioteca Faker.
├── sql/
│   ├── 01_schema_postgres.sql    # DDL: Tabelas, constraints, chaves estrangeiras e índices
│   ├── 02_seed_data.sql          # DML: Cadastro de equipes, analistas, sistemas e SLAs
│   └── 03_analytics_views.sql    # Consultas analíticas e Views para relatórios gerenciais
│   └── 04_Views.sql              # Código das Views para consulta facilitada.
│   └── 05_Consulta.sql           # Comandos para consulta direta no banco
└── README.md
```

---

## 📈 Principais Indicadores Analisados (SQL)

As consultas disponíveis na pasta `sql/` respondem às seguintes perguntas de negócio:
1. **Taxa de Cumprimento de SLA e MTTR por Sistema:** identifica quais sistemas *Core* sofrem mais violações de prazo.
2. **Monitoramento Proativo (Risco de Estouro):** lista chamados em aberto com menos de 2 horas para o vencimento do SLA.
3. **Desempenho e Qualidade por Analista:** cruza volume de entregas com tempo médio de resolução e taxa de reabertura utilizando `RANK() OVER (PARTITION BY ...)`.

---

## 👤 Autor

**[Luiz Marques]**
Graduado em Ciência da Computação | Pós-graduado em Dados  
[LinkedIn](https://linkedin.com) • [GitHub](https://github.com)


