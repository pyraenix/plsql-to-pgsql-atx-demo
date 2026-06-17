-- Oracle PL/SQL: Get customer orders with status filtering
CREATE OR REPLACE FUNCTION get_customer_orders(
    p_customer_id IN NUMBER,
    p_status IN VARCHAR2 DEFAULT NULL
) RETURN SYS_REFCURSOR IS
    v_cursor SYS_REFCURSOR;
BEGIN
    IF p_status IS NULL THEN
        OPEN v_cursor FOR
            SELECT o.order_id, o.order_date, o.status, o.total_amount,
                   c.customer_name, c.email
            FROM orders o
            JOIN customers c ON c.customer_id = o.customer_id
            WHERE o.customer_id = p_customer_id
            ORDER BY o.order_date DESC;
    ELSE
        OPEN v_cursor FOR
            SELECT o.order_id, o.order_date, o.status, o.total_amount,
                   c.customer_name, c.email
            FROM orders o
            JOIN customers c ON c.customer_id = o.customer_id
            WHERE o.customer_id = p_customer_id
              AND o.status = p_status
            ORDER BY o.order_date DESC;
    END IF;

    RETURN v_cursor;

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Error: ' || SQLERRM);
        RAISE;
END get_customer_orders;
/
