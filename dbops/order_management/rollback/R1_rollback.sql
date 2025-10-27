-- ==================================================================
-- Script: R1_rollback.sql
-- Purpose: Rollback script for initial deployment (idempotent)
-- Author: DevOps Team
-- Date: 2025-01-15
-- WARNING: This will drop all objects created in initial deployment
-- ==================================================================

-- Drop procedures (idempotent)
DROP PROCEDURE IF EXISTS app.create_order_with_items CASCADE;
DROP PROCEDURE IF EXISTS app.update_order_status CASCADE;

-- Drop functions (idempotent)
DROP FUNCTION IF EXISTS app.get_customer_order_count CASCADE;
DROP FUNCTION IF EXISTS app.calculate_order_total CASCADE;
DROP FUNCTION IF EXISTS app.update_updated_at_column CASCADE;

-- Drop indexes (idempotent)
DROP INDEX IF EXISTS app.idx_orders_date_status;
DROP INDEX IF EXISTS app.idx_order_items_order_id;
DROP INDEX IF EXISTS app.idx_orders_status;
DROP INDEX IF EXISTS app.idx_orders_customer_id;
DROP INDEX IF EXISTS app.idx_customers_email;

-- Drop tables in reverse order of dependencies (idempotent)
DROP TABLE IF EXISTS app.order_items CASCADE;
DROP TABLE IF EXISTS app.orders CASCADE;
DROP TABLE IF EXISTS app.order_status_master CASCADE;
DROP TABLE IF EXISTS app.customers CASCADE;

-- Drop schemas (idempotent)
DROP SCHEMA IF EXISTS audit CASCADE;
DROP SCHEMA IF EXISTS app CASCADE;

-- Note: We don't drop the database itself in rollback
-- If you need to drop the database, do it manually:
-- DROP DATABASE IF EXISTS order_management;

RAISE NOTICE 'Rollback completed successfully';