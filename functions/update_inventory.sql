-- Oracle PL/SQL: Update inventory after order placement
CREATE OR REPLACE PROCEDURE update_inventory(
    p_order_id IN NUMBER
) IS
    v_product_id NUMBER;
    v_quantity NUMBER;
    v_available NUMBER;

    CURSOR c_order_items IS
        SELECT product_id, quantity
        FROM order_items
        WHERE order_id = p_order_id;

    e_insufficient_stock EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_insufficient_stock, -20001);

BEGIN
    FOR item IN c_order_items LOOP
        -- Check available stock
        SELECT stock_quantity INTO v_available
        FROM products
        WHERE product_id = item.product_id
        FOR UPDATE;  -- Row-level lock

        IF v_available < item.quantity THEN
            RAISE_APPLICATION_ERROR(-20001,
                'Insufficient stock for product ' || item.product_id ||
                '. Available: ' || v_available || ', Requested: ' || item.quantity);
        END IF;

        -- Deduct stock
        UPDATE products
        SET stock_quantity = stock_quantity - item.quantity,
            last_updated = SYSDATE
        WHERE product_id = item.product_id;

        -- Log inventory change
        INSERT INTO inventory_log (product_id, change_type, quantity, order_id, created_at)
        VALUES (item.product_id, 'DEDUCT', -item.quantity, p_order_id, SYSDATE);
    END LOOP;

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Inventory updated for order: ' || p_order_id);

EXCEPTION
    WHEN e_insufficient_stock THEN
        ROLLBACK;
        RAISE;
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error updating inventory: ' || SQLERRM);
        RAISE;
END update_inventory;
/
