-- PostgreSQL PL/pgSQL: Process a refund with validation and audit trail
CREATE OR REPLACE PROCEDURE process_refund(
    p_order_id NUMERIC,
    p_reason VARCHAR,
    OUT p_refund_amount NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_order_status VARCHAR(20);
    v_order_total NUMERIC;
    v_refund_id NUMERIC;
    v_already_refunded NUMERIC;
    item RECORD;
BEGIN
    -- Validate order exists and is eligible for refund
    SELECT status, total_amount INTO v_order_status, v_order_total
    FROM orders
    WHERE order_id = p_order_id;

    IF v_order_status NOT IN ('COMPLETED', 'SHIPPED') THEN
        RAISE EXCEPTION 'Order % is not eligible for refund. Status: %', p_order_id, v_order_status;
    END IF;

    -- Check if already fully refunded
    SELECT COALESCE(SUM(refund_amount), 0) INTO v_already_refunded
    FROM refunds
    WHERE order_id = p_order_id
      AND status = 'APPROVED';

    IF v_already_refunded >= v_order_total THEN
        RAISE EXCEPTION 'Order already fully refunded';
    END IF;

    -- Calculate refund (remaining amount)
    p_refund_amount := v_order_total - v_already_refunded;

    -- Create refund record
    v_refund_id := nextval('refund_seq');

    INSERT INTO refunds (refund_id, order_id, refund_amount, reason, status, created_at)
    VALUES (v_refund_id, p_order_id, p_refund_amount, p_reason, 'APPROVED', NOW());

    -- Update order status
    UPDATE orders
    SET status = 'REFUNDED', updated_at = NOW()
    WHERE order_id = p_order_id;

    -- Restore inventory
    FOR item IN (SELECT product_id, quantity FROM order_items WHERE order_id = p_order_id) LOOP
        UPDATE products
        SET stock_quantity = stock_quantity + item.quantity
        WHERE product_id = item.product_id;

        INSERT INTO inventory_log (product_id, change_type, quantity, order_id, created_at)
        VALUES (item.product_id, 'RESTORE', item.quantity, p_order_id, NOW());
    END LOOP;

    -- Transaction managed by caller

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE EXCEPTION 'Order not found: %', p_order_id;
    WHEN OTHERS THEN
        RAISE;
END;
$$;
