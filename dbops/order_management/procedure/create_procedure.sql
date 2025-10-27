-- ==================================================================
-- Script: create_procedure.sql
-- Purpose: Create stored procedures (idempotent)
-- Author: DevOps Team
-- Date: 2025-01-15
-- ==================================================================

-- Procedure to create a new order with items
CREATE OR REPLACE PROCEDURE app.create_order_with_items(
    p_customer_id INTEGER,
    p_shipping_address TEXT,
    p_items JSONB,  -- Format: [{"product_name": "...", "quantity": 1, "unit_price": 10.00}]
    OUT p_order_id INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_item JSONB;
    v_total NUMERIC(10, 2) := 0;
BEGIN
    -- Insert order header
    INSERT INTO app.orders (customer_id, shipping_address, status, total_amount)
    VALUES (p_customer_id, p_shipping_address, 'pending', 0.00)
    RETURNING order_id INTO p_order_id;
    
    -- Insert order items
    FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
    LOOP
        INSERT INTO app.order_items (order_id, product_name, quantity, unit_price)
        VALUES (
            p_order_id,
            v_item->>'product_name',
            (v_item->>'quantity')::INTEGER,
            (v_item->>'unit_price')::NUMERIC
        );
    END LOOP;
    
    -- Update order total
    v_total := app.calculate_order_total(p_order_id);
    UPDATE app.orders SET total_amount = v_total WHERE order_id = p_order_id;
    
    RAISE NOTICE 'Order % created successfully with total amount %', p_order_id, v_total;
END;
$$;

-- Procedure to update order status
CREATE OR REPLACE PROCEDURE app.update_order_status(
    p_order_id INTEGER,
    p_new_status VARCHAR(20)
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Validate status exists in master data
    IF NOT EXISTS (
        SELECT 1 FROM app.order_status_master 
        WHERE status_code = p_new_status AND is_active = true
    ) THEN
        RAISE EXCEPTION 'Invalid order status: %', p_new_status;
    END IF;
    
    -- Update order status
    UPDATE app.orders 
    SET status = p_new_status, updated_at = CURRENT_TIMESTAMP
    WHERE order_id = p_order_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order % not found', p_order_id;
    END IF;
    
    RAISE NOTICE 'Order % status updated to %', p_order_id, p_new_status;
END;
$$;