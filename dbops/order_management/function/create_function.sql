-- ==================================================================
-- Script: create_function.sql
-- Purpose: Create database functions (idempotent)
-- Author: DevOps Team
-- Date: 2025-01-15
-- ==================================================================

-- Function to update the updated_at timestamp
CREATE OR REPLACE FUNCTION app.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Function to calculate order total
CREATE OR REPLACE FUNCTION app.calculate_order_total(p_order_id INTEGER)
RETURNS NUMERIC AS $$
DECLARE
    v_total NUMERIC(10, 2);
BEGIN
    SELECT COALESCE(SUM(subtotal), 0.00)
    INTO v_total
    FROM app.order_items
    WHERE order_id = p_order_id;
    
    RETURN v_total;
END;
$$ LANGUAGE plpgsql;

-- Function to get customer order count
CREATE OR REPLACE FUNCTION app.get_customer_order_count(p_customer_id INTEGER)
RETURNS INTEGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    SELECT COUNT(*)
    INTO v_count
    FROM app.orders
    WHERE customer_id = p_customer_id;
    
    RETURN v_count;
END;
$$ LANGUAGE plpgsql;