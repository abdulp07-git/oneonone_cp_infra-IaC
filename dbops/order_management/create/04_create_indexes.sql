-- ==================================================================
-- Script: 04_create_indexes.sql
-- Purpose: Create indexes for performance optimization (idempotent)
-- Author: DevOps Team
-- Date: 2025-01-15
-- ==================================================================

-- Index on customers email for faster lookups
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_indexes 
        WHERE schemaname = 'app' 
        AND tablename = 'customers' 
        AND indexname = 'idx_customers_email'
    ) THEN
        CREATE INDEX idx_customers_email ON app.customers(email);
        RAISE NOTICE 'Index idx_customers_email created';
    ELSE
        RAISE NOTICE 'Index idx_customers_email already exists';
    END IF;
END$$;

-- Index on orders customer_id for faster joins
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_indexes 
        WHERE schemaname = 'app' 
        AND tablename = 'orders' 
        AND indexname = 'idx_orders_customer_id'
    ) THEN
        CREATE INDEX idx_orders_customer_id ON app.orders(customer_id);
        RAISE NOTICE 'Index idx_orders_customer_id created';
    ELSE
        RAISE NOTICE 'Index idx_orders_customer_id already exists';
    END IF;
END$$;

-- Index on orders status for filtering
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_indexes 
        WHERE schemaname = 'app' 
        AND tablename = 'orders' 
        AND indexname = 'idx_orders_status'
    ) THEN
        CREATE INDEX idx_orders_status ON app.orders(status);
        RAISE NOTICE 'Index idx_orders_status created';
    ELSE
        RAISE NOTICE 'Index idx_orders_status already exists';
    END IF;
END$$;

-- Index on order_items order_id for faster joins
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_indexes 
        WHERE schemaname = 'app' 
        AND tablename = 'order_items' 
        AND indexname = 'idx_order_items_order_id'
    ) THEN
        CREATE INDEX idx_order_items_order_id ON app.order_items(order_id);
        RAISE NOTICE 'Index idx_order_items_order_id created';
    ELSE
        RAISE NOTICE 'Index idx_order_items_order_id already exists';
    END IF;
END$$;

-- Composite index for date range queries
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_indexes 
        WHERE schemaname = 'app' 
        AND tablename = 'orders' 
        AND indexname = 'idx_orders_date_status'
    ) THEN
        CREATE INDEX idx_orders_date_status ON app.orders(order_date, status);
        RAISE NOTICE 'Index idx_orders_date_status created';
    ELSE
        RAISE NOTICE 'Index idx_orders_date_status already exists';
    END IF;
END$$;