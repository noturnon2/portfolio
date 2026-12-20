# Carga de dados iniciais (equipes, categorias, SLAs)

-- USE monitoramento_sla;
-- Dados fictícios usados meramente como ilustração. 

INSERT INTO politicas_sla (prioridade, tempo_primeira_resposta_min, tempo_resolucao_max_horas) VALUES
('Crítica', 15, 4),
('Alta', 30, 8),
('Média', 120, 24),
('Baixa', 240, 72);

INSERT INTO equipes (nome_equipe, nivel_suporte) VALUES
('Central de Serviços', 'N1 - Service Desk'),
('Sustentação ERP & Faturamento', 'N2 - Sustentação'),
('Integrações & APIs', 'N2 - Sustentação'),
('Infraestrutura & Banco de Dados', 'N3 - Engenharia/Infra');

INSERT INTO sistemas (nome_sistema, criticidade_negocio) VALUES
('ERP Corporativo', 'Core'),
('Portal de Pagamentos & PIX', 'Core'),
('Gateway de APIs', 'Core'),
('CRM Comercial', 'Apoio'),
('Intranet RH', 'Interno');

INSERT INTO analistas (nome, email, id_equipe) VALUES
('Carlos Mendes', 'carlos.mendes@empresa.com', 1),
('Fernanda Lima', 'fernanda.lima@empresa.com', 1),
('Ricardo Souza', 'ricardo.souza@empresa.com', 2),
('Juliana Costa', 'juliana.costa@empresa.com', 2),
('Marcos Vinicius', 'marcos.vinicius@empresa.com', 3),
('Patrícia Alves', 'patricia.alves@empresa.com', 4);
