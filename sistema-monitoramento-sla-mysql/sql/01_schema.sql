 # Criação das tabelas, chaves e índices

CREATE DATABASE monitoramento_sla WITH ENCODING = 'UTF8'; -- Rode apenas o CREATE DATABASE sozinho

-- Execute este bloco já conectado dentro do banco "monitoramento_sla"

CREATE TYPE nivel_suporte_enum AS ENUM ('N1 - Service Desk', 'N2 - Sustentação', 'N3 - Engenharia/Infra');
CREATE TYPE prioridade_enum AS ENUM ('Baixa', 'Média', 'Alta', 'Crítica');
CREATE TYPE criticidade_negocio_enum AS ENUM ('Core', 'Apoio', 'Interno');
CREATE TYPE tipo_ticket_enum AS ENUM ('Incidente', 'Requisição', 'Problema');
CREATE TYPE status_chamado_enum AS ENUM ('Aberto', 'Em Atendimento', 'Pendente Terceiro', 'Resolvido', 'Cancelado');

CREATE TABLE equipes (
    id_equipe INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome_equipe VARCHAR(80) NOT NULL UNIQUE,
    nivel_suporte nivel_suporte_enum NOT NULL
);

CREATE TABLE analistas (
    id_analista INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome VARCHAR(120) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    id_equipe INT NOT NULL,
    ativo BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_analista_equipe FOREIGN KEY (id_equipe) REFERENCES equipes(id_equipe)
);

CREATE TABLE politicas_sla (
    id_sla INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    prioridade prioridade_enum NOT NULL UNIQUE,
    tempo_primeira_resposta_min INT NOT NULL,
    tempo_resolucao_max_horas INT NOT NULL
);

CREATE TABLE sistemas (
    id_sistema INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome_sistema VARCHAR(100) NOT NULL UNIQUE,
    criticidade_negocio criticidade_negocio_enum NOT NULL
);

CREATE TABLE chamados (
    id_chamado INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    protocolo VARCHAR(20) NOT NULL UNIQUE,
    titulo VARCHAR(180) NOT NULL,
    tipo_ticket tipo_ticket_enum NOT NULL,
    status status_chamado_enum NOT NULL,
    id_sistema INT NOT NULL,
    id_sla INT NOT NULL,
    id_equipe_atual INT NOT NULL,
    id_analista_responsavel INT NULL,
    data_abertura TIMESTAMP NOT NULL,
    data_primeira_resposta TIMESTAMP NULL,
    data_fechamento TIMESTAMP NULL,
    reaberto BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_chamado_sistema FOREIGN KEY (id_sistema) REFERENCES sistemas(id_sistema),
    CONSTRAINT fk_chamado_sla FOREIGN KEY (id_sla) REFERENCES politicas_sla(id_sla),
    CONSTRAINT fk_chamado_equipe FOREIGN KEY (id_equipe_atual) REFERENCES equipes(id_equipe),
    CONSTRAINT fk_chamado_analista FOREIGN KEY (id_analista_responsavel) REFERENCES analistas(id_analista)
);

CREATE INDEX idx_status_abertura ON chamados (status, data_abertura);
CREATE INDEX idx_sistema_sla ON chamados (id_sistema, id_sla);

CREATE TABLE historico_chamados (
    id_historico INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_chamado INT NOT NULL,
    id_equipe_origem INT NULL,
    id_equipe_destino INT NOT NULL,
    status_anterior VARCHAR(30) NULL,
    status_novo VARCHAR(30) NOT NULL,
    data_evento TIMESTAMP NOT NULL,
    observacao VARCHAR(255) NULL,
    CONSTRAINT fk_hist_chamado FOREIGN KEY (id_chamado) REFERENCES chamados(id_chamado)
);

