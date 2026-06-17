# Oracle PL/SQL Functions — Before Migration

This directory contains Oracle PL/SQL stored procedures and functions for an
e-commerce order management system.

## Functions

- `calculate_order_total.sql` — Calculates order total with tax and bulk discount
- `get_customer_orders.sql` — Returns customer orders with optional status filter (uses REF CURSOR)
- `update_inventory.sql` — Deducts inventory after order placement (with row locking)
- `process_refund.sql` — Processes refund with validation, audit trail, and inventory restore

## Oracle-specific patterns used

- `SYS_REFCURSOR` for returning result sets
- `DBMS_OUTPUT.PUT_LINE` for logging
- `RAISE_APPLICATION_ERROR` for custom exceptions
- `PRAGMA EXCEPTION_INIT` for exception binding
- `SYSDATE` for current timestamp
- `NVL()` for null handling
- `sequence.NEXTVAL` for ID generation
- `SELECT ... FROM DUAL` for sequence access
- `FOR UPDATE` row locking
- `PLS_INTEGER`, `%TYPE`, record types
- Explicit `COMMIT`/`ROLLBACK` in procedures
