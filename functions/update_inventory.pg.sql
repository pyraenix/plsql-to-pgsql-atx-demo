-- PostgreSQL PL/pgSQL: Update inventory after order placement
CREATE OR REPLACE PROCEDURE update_inventory(
    p_order_id NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_product_id NUMERIC;
    v_quantity NUMERIC;
    v_available NUMERIC;

    CURSOR c_order_items FOR
        SELECT product_id, quantity
        FROM order_items
        WHERE order_id = p_order_id;
BEGIN
    FOR item IN c_order_items LOOP
        -- Check available stock
        SELECT stock_quantity INTO v_available
        FROM products
        WHERE product_id = item.product_id
        FOR UPDATE;  -- Row-level lock

        IF v_available < item.quantity THEN
            RAISE EXCEPTION 'Insufficient stock for product %. Available: %, Requested: %',
                item.product_id, v_available, item.quantity;
        END IF;

        -- Deduct stock
        UPDATE products
        SET stock_quantity = stock_quantity - item.quantity,
            last_updated = NOW()
        WHERE product_id = item.product_id;

        -- Log inventory change
        INSERT INTO inventory_log (product_id, change_type, quantity, order_id, created_at)
        VALUES (item.product_id, 'DEDUCT', -item.quantity, p_order_id, NOW());
    END LOOP;

    -- Transaction managed by caller

    RAISE NOTICE 'Inventory updated for order: %', p_order_id;

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Error updating inventory: %', SQLERRM;
        RAISE;
END;
$$;
