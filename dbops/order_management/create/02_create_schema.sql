-- ==================================================================
-- Script: 02_create_schema.sql
-- Purpose: Create schemas for order management system (idempotent)
-- Author: DevOps Team
-- Date: 2025-01-15
-- ==================================================================

-- Create main application schema
CREATE SCHEMA IF NOT EXISTS app;

-- Create schema for audit/logging
CREATE SCHEMA IF NOT EXISTS audit;

-- Set search path to include our schemas
ALTER DATABASE order_management SET search_path TO app, audit, public;

-- Grant usage permissions (adjust based on your user setup)
-- GRANT USAGE ON SCHEMA app TO your_app_user;
-- GRANT USAGE ON SCHEMA audit TO your_app_user;