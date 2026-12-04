DROP DATABASE IF EXISTS db_techmart;
CREATE DATABASE db_techmart;
USE db_techmart;
/* =====================================================================
   HOMOLOGAÇÃO TÉCNICA: TECHMART CORPORATE SYSTEMS (db_techmart)
   CANDIDATO(A): Igor Del Passo Oliveira
   TURMA: 2º E.M | DATA: 09/12/2026
   ARQUIVO: 01_sprint1_ddl.sql
   ===================================================================== */

-- 1. Tabela de Regiões
CREATE TABLE regioes (
    id_regiao INT PRIMARY KEY AUTO_INCREMENT,
    nome_regiao VARCHAR(50) NOT NULL UNIQUE
);

-- 2. Tabela de Filiais
CREATE TABLE filiais (
    id_filial INT PRIMARY KEY AUTO_INCREMENT,
    nome_filial VARCHAR(100) NOT NULL UNIQUE,
    cidade VARCHAR(100) NOT NULL,
    id_regiao INT NOT NULL,
    CONSTRAINT fk_filial_regiao FOREIGN KEY (id_regiao) REFERENCES regioes(id_regiao)
);

-- 3. Tabela de Departamentos
CREATE TABLE departamentos (
    id_departamento INT PRIMARY KEY AUTO_INCREMENT,
    nome_departamento VARCHAR(50) NOT NULL UNIQUE
);

-- 4. Tabela de Colaboradores (com auto-relacionamento para Supervisão)
CREATE TABLE colaboradores (
    id_colaborador INT PRIMARY KEY AUTO_INCREMENT,
    matricula VARCHAR(20) NOT NULL UNIQUE,
    nome_completo VARCHAR(100) NOT NULL,
    email_corporativo VARCHAR(100) NOT NULL UNIQUE,
    cargo VARCHAR(50) NOT NULL,
    salario_mensal DECIMAL(10, 2) NOT NULL,
    id_filial INT NOT NULL,
    id_departamento INT NULL, -- Permite NULL para estagiários/trainees em rotação
    id_supervisor INT NULL,   -- Permite NULL apenas para a Diretoria Geral
    CONSTRAINT fk_colaborador_filial FOREIGN KEY (id_filial) REFERENCES filiais(id_filial),
    CONSTRAINT fk_colaborador_departamento FOREIGN KEY (id_departamento) REFERENCES departamentos(id_departamento),
    CONSTRAINT fk_colaborador_supervisor FOREIGN KEY (id_supervisor) REFERENCES colaboradores(id_colaborador)
);

-- 5. Tabela de Clientes
CREATE TABLE clientes (
    id_cliente INT PRIMARY KEY AUTO_INCREMENT,
    nome_razao_social VARCHAR(120) NOT NULL,
    numero_documento VARCHAR(18) NOT NULL UNIQUE, -- Suporta CPF e CNPJ sem perder zeros
    tipo_pessoa ENUM('PF', 'PJ') NOT NULL,
    cidade VARCHAR(100) NOT NULL
);

-- 6. Tabela de Categorias
CREATE TABLE categorias (
    id_categoria INT PRIMARY KEY AUTO_INCREMENT,
    nome_categoria VARCHAR(50) NOT NULL UNIQUE
);

-- 7. Tabela de Produtos
CREATE TABLE produtos (
    id_produto INT PRIMARY KEY AUTO_INCREMENT,
    nome_comercial VARCHAR(100) NOT NULL UNIQUE,
    preco_unitario DECIMAL(10, 2) NOT NULL,
    estoque INT NOT NULL DEFAULT 0,
    id_categoria INT NOT NULL,
    CONSTRAINT fk_produto_categoria FOREIGN KEY (id_categoria) REFERENCES categorias(id_categoria)
);

-- 8. Tabela de Pedidos
CREATE TABLE pedidos (
    id_pedido INT PRIMARY KEY AUTO_INCREMENT,
    data_compra DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    id_filial INT NOT NULL,
    id_colaborador INT NOT NULL,
    id_cliente INT NULL, -- Permite NULL para vendas rápidas no balcão sem identificação
    valor_total DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    CONSTRAINT fk_pedido_filial FOREIGN KEY (id_filial) REFERENCES filiais(id_filial),
    CONSTRAINT fk_pedido_colaborador FOREIGN KEY (id_colaborador) REFERENCES colaboradores(id_colaborador),
    CONSTRAINT fk_pedido_cliente FOREIGN KEY (id_cliente) REFERENCES clientes(id_cliente)
);

-- 9. Tabela Associativa: Itens do Pedido
CREATE TABLE itens_pedido (
    id_item INT PRIMARY KEY AUTO_INCREMENT,
    id_pedido INT NOT NULL,
    id_produto INT NOT NULL,
    quantidade INT NOT NULL,
    preco_unitario_venda DECIMAL(10, 2) NOT NULL DEFAULT 0.00, -- Permite omissão no INSERT para a trigger preencher
    CONSTRAINT fk_item_pedido FOREIGN KEY (id_pedido) REFERENCES pedidos(id_pedido),
    CONSTRAINT fk_item_produto FOREIGN KEY (id_produto) REFERENCES produtos(id_produto)
);

-- 10. Tabela de Log de Auditoria
CREATE TABLE log_auditoria_operacoes (
    id_log INT PRIMARY KEY AUTO_INCREMENT,
    data_hora DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipo_operacao VARCHAR(20) NOT NULL,
    descricao_evento VARCHAR(500) NOT NULL,
    usuario_banco VARCHAR(100) NOT NULL DEFAULT (CURRENT_USER()),
    CONSTRAINT chk_tipo_operacao CHECK (tipo_operacao IN ('INSERT', 'UPDATE', 'DELETE', 'SELECT'))
);
