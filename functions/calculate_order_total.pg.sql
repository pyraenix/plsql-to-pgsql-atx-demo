-- PostgreSQL PL/pgSQL: Calculate order total with tax and discount
CREATE OR REPLACE FUNCTION calculate_order_total(
    p_order_id NUMERIC
) RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_subtotal NUMERIC := 0;
    v_tax_rate NUMERIC := 0.08;
    v_discount NUMERIC := 0;
    v_total NUMERIC;
    v_item_count NUMERIC;

    CURSOR c_items FOR
        SELECT unit_price, quantity
        FROM order_items
        WHERE order_id = p_order_id;
BEGIN
    -- Calculate subtotal
    FOR rec IN c_items LOOP
        v_subtotal := v_subtotal + (rec.unit_price * rec.quantity);
    END LOOP;

    -- Get item count for bulk discount
    SELECT COUNT(*) INTO v_item_count
    FROM order_items
    WHERE order_id = p_order_id;

    -- Apply bulk discount
    IF v_item_count >= 10 THEN
        v_discount := v_subtotal * 0.15;
    ELSIF v_item_count >= 5 THEN
        v_discount := v_subtotal * 0.10;
    ELSIF v_item_count >= 3 THEN
        v_discount := v_subtotal * 0.05;
    END IF;

    -- Calculate total with tax
    v_total := (v_subtotal - v_discount) * (1 + v_tax_rate);

    RETURN ROUND(v_total, 2);

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE NOTICE 'Order not found: %', p_order_id;
        RETURN NULL;
    WHEN OTHERS THEN
        RAISE NOTICE 'Error calculating total: %', SQLERRM;
        RAISE;
END;
$$;
