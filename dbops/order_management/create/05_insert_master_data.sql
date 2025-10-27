-- ==================================================================
-- Script: 05_insert_master_data.sql
-- Purpose: Insert master/reference data (idempotent)
-- Author: DevOps Team
-- Date: 2025-01-15
-- ==================================================================

-- Insert order status master data
-- Using ON CONFLICT DO NOTHING ensures idempotency

INSERT INTO app.order_status_master (status_code, status_name, description, display_order, is_active)
VALUES 
    ('pending', 'Pending', 'Order received, awaiting processing', 1, true),
    ('confirmed', 'Confirmed', 'Order confirmed and being prepared', 2, true),
    ('processing', 'Processing', 'Order is being processed', 3, true),
    ('shipped', 'Shipped', 'Order has been shipped', 4, true),
    ('delivered', 'Delivered', 'Order delivered to customer', 5, true),
    ('cancelled', 'Cancelled', 'Order cancelled by customer or system', 6, true),
    ('refunded', 'Refunded', 'Order refunded', 7, true),
    ('failed', 'Failed', 'Order processing failed', 8, true)
ON CONFLICT (status_code) DO NOTHING;

-- Verify insertion
DO $$
DECLARE
    record_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO record_count FROM app.order_status_master;
    RAISE NOTICE 'Total order status records: %', record_count;
END$$;