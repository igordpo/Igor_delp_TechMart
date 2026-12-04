USE db_techmart;
/* =====================================================================
   HOMOLOGAÇÃO TÉCNICA: TECHMART CORPORATE SYSTEMS (db_techmart)
   CANDIDATO(A): [Igor Del Passo Oliveira]
   TURMA: [2º E.M] | DATA: [09/12/2026]
   ARQUIVO: [Ex: 03_sprint3_ddl.sql]
   ===================================================================== */

DELIMITER //

CREATE PROCEDURE sp_aplicar_desconto_categoria(
    IN p_id_categoria INT,
    IN p_percentual DECIMAL(5,2)
)
BEGIN
    DECLARE v_qtd_afetados INT DEFAULT 0;

    IF p_percentual <= 0 OR p_percentual > 50 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Erro: O percentual de desconto deve ser maior que 0% e no máximo 50%.';
    ELSE
        UPDATE produtos
        SET preco_unitario = ROUND(preco_unitario * (1 - (p_percentual / 100)), 2)
        WHERE id_categoria = p_id_categoria;

        SET v_qtd_afetados = ROW_COUNT();

        INSERT INTO log_auditoria_operacoes (tipo_operacao, descricao_evento)
        VALUES (
            'UPDATE',
            CONCAT('Campanha Promocional: Desconto de ', p_percentual, '% aplicado na categoria ID ', p_id_categoria, '. Produtos remarcados: ', v_qtd_afetados, '.')
        );
    END IF;
END //

CREATE FUNCTION fn_classificar_fidelidade_cliente(p_id_cliente INT)
RETURNS VARCHAR(30)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total_gasto DECIMAL(10,2);

    SELECT COALESCE(SUM(valor_total), 0.00)
    INTO v_total_gasto
    FROM pedidos
    WHERE id_cliente = p_id_cliente;

    IF v_total_gasto > 10000.00 THEN
        RETURN 'DIAMANTE';
    ELSEIF v_total_gasto >= 2000.00 THEN
        RETURN 'OURO';
    ELSEIF v_total_gasto >= 1.00 THEN
        RETURN 'PRATA';
    ELSE
        RETURN 'PROSPECT (SEM COMPRAS)';
    END IF;
END //

-- =====================================================================
-- PARTE 3.2: BLINDAGEM REATIVA DE ESTOQUE E FATURAMENTO (TRIGGERS)
-- =====================================================================

CREATE TRIGGER trg_itens_pedido_before_insert
BEFORE INSERT ON itens_pedido
FOR EACH ROW
BEGIN
    DECLARE v_estoque_atual INT;
    DECLARE v_preco_tabela DECIMAL(10,2);

    SELECT estoque, preco_unitario
    INTO v_estoque_atual, v_preco_tabela
    FROM produtos
    WHERE id_produto = NEW.id_produto;

    IF NEW.quantidade > v_estoque_atual THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Erro de Estoque: Quantidade solicitada excede o saldo disponível na prateleira.';
    END IF;

    IF NEW.preco_unitario_venda IS NULL OR NEW.preco_unitario_venda <= 0 THEN
        SET NEW.preco_unitario_venda = v_preco_tabela;
    END IF;
END //

CREATE TRIGGER trg_itens_pedido_after_insert
AFTER INSERT ON itens_pedido
FOR EACH ROW
BEGIN
    DECLARE v_subtotal DECIMAL(10,2);
    SET v_subtotal = NEW.quantidade * NEW.preco_unitario_venda;

    UPDATE produtos
    SET estoque = estoque - NEW.quantidade
    WHERE id_produto = NEW.id_produto;

    UPDATE pedidos
    SET valor_total = valor_total + v_subtotal
    WHERE id_pedido = NEW.id_pedido;

    INSERT INTO log_auditoria_operacoes (tipo_operacao, descricao_evento)
    VALUES (
        'INSERT',
        CONCAT('Venda de Item: Baixa de ', NEW.quantidade, ' un. do produto ID ', NEW.id_produto, ' no pedido ID ', NEW.id_pedido, '. Subtotal adicionado: R$ ', v_subtotal)
    );
END //

CREATE TRIGGER trg_itens_pedido_after_delete
AFTER DELETE ON itens_pedido
FOR EACH ROW
BEGIN
    DECLARE v_subtotal DECIMAL(10,2);
    SET v_subtotal = OLD.quantidade * OLD.preco_unitario_venda;

    UPDATE produtos
    SET estoque = estoque + OLD.quantidade
    WHERE id_produto = OLD.id_produto;

    UPDATE pedidos
    SET valor_total = valor_total - v_subtotal
    WHERE id_pedido = OLD.id_pedido;

    INSERT INTO log_auditoria_operacoes (tipo_operacao, descricao_evento)
    VALUES (
        'DELETE',
        CONCAT('Estorno de Item: Devolução de ', OLD.quantidade, ' un. do produto ID ', OLD.id_produto, ' no pedido ID ', OLD.id_pedido, '. Subtotal abatido: R$ ', v_subtotal)
    );
END //

DELIMITER ;

-- =====================================================================
-- PARTE 3.3: PERFIS DE ACESSO E SEGURANÇA DA INFORMAÇÃO (DCL)
-- =====================================================================

CREATE USER 'admin_dba'@'localhost' IDENTIFIED BY 'Dba@Tech2026';
GRANT ALL PRIVILEGES ON db_techmart.* TO 'admin_dba'@'localhost' WITH GRANT OPTION;

CREATE USER 'gerente_comercial'@'localhost' IDENTIFIED BY 'Gerente@2026';
GRANT SELECT ON db_techmart.* TO 'gerente_comercial'@'localhost';
GRANT INSERT, UPDATE, DELETE ON db_techmart.produtos TO 'gerente_comercial'@'localhost';
GRANT EXECUTE ON PROCEDURE db_techmart.sp_aplicar_desconto_categoria TO 'gerente_comercial'@'localhost';
GRANT EXECUTE ON FUNCTION db_techmart.fn_classificar_fidelidade_cliente TO 'gerente_comercial'@'localhost';

CREATE USER 'operador_pdv'@'localhost' IDENTIFIED BY 'Pdv@2026';
GRANT SELECT ON db_techmart.produtos TO 'operador_pdv'@'localhost';
GRANT SELECT ON db_techmart.clientes TO 'operador_pdv'@'localhost';
GRANT SELECT, INSERT ON db_techmart.pedidos TO 'operador_pdv'@'localhost';
GRANT SELECT, INSERT ON db_techmart.itens_pedido TO 'operador_pdv'@'localhost';

REVOKE INSERT, UPDATE, DELETE ON db_techmart.produtos FROM 'gerente_comercial'@'localhost';

FLUSH PRIVILEGES;
