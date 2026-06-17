-- Oracle PL/SQL: Process a refund with validation and audit trail
CREATE OR REPLACE PROCEDURE process_refund(
    p_order_id IN NUMBER,
    p_reason IN VARCHAR2,
    p_refund_amount OUT NUMBER
) IS
    v_order_status VARCHAR2(20);
    v_order_total NUMBER;
    v_refund_id NUMBER;
    v_already_refunded NUMBER;

    TYPE t_item_rec IS RECORD (
        product_id NUMBER,
        quantity NUMBER,
        unit_price NUMBER
    );
    TYPE t_items_tab IS TABLE OF t_item_rec INDEX BY PLS_INTEGER;
    v_items t_items_tab;
    v_idx PLS_INTEGER := 0;

BEGIN
    -- Validate order exists and is eligible for refund
    SELECT status, total_amount INTO v_order_status, v_order_total
    FROM orders
    WHERE order_id = p_order_id;

    IF v_order_status NOT IN ('COMPLETED', 'SHIPPED') THEN
        RAISE_APPLICATION_ERROR(-20002,
            'Order ' || p_order_id || ' is not eligible for refund. Status: ' || v_order_status);
    END IF;

    -- Check if already fully refunded
    SELECT NVL(SUM(refund_amount), 0) INTO v_already_refunded
    FROM refunds
    WHERE order_id = p_order_id
      AND status = 'APPROVED';

    IF v_already_refunded >= v_order_total THEN
        RAISE_APPLICATION_ERROR(-20003, 'Order already fully refunded');
    END IF;

    -- Calculate refund (remaining amount)
    p_refund_amount := v_order_total - v_already_refunded;

    -- Create refund record
    SELECT refund_seq.NEXTVAL INTO v_refund_id FROM DUAL;

    INSERT INTO refunds (refund_id, order_id, refund_amount, reason, status, created_at)
    VALUES (v_refund_id, p_order_id, p_refund_amount, p_reason, 'APPROVED', SYSDATE);

    -- Update order status
    UPDATE orders
    SET status = 'REFUNDED', updated_at = SYSDATE
    WHERE order_id = p_order_id;

    -- Restore inventory
    FOR item IN (SELECT product_id, quantity FROM order_items WHERE order_id = p_order_id) LOOP
        UPDATE products
        SET stock_quantity = stock_quantity + item.quantity
        WHERE product_id = item.product_id;

        INSERT INTO inventory_log (product_id, change_type, quantity, order_id, created_at)
        VALUES (item.product_id, 'RESTORE', item.quantity, p_order_id, SYSDATE);
    END LOOP;

    COMMIT;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20004, 'Order not found: ' || p_order_id);
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END process_refund;
/
