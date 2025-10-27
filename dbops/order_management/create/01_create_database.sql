-- ==================================================================
-- Script: 01_create_database.sql
-- Purpose: Create the order_management database (idempotent)
-- Author: DevOps Team
-- Date: 2025-01-15
-- ==================================================================

-- Create database only if it doesn't exist
-- This uses PostgreSQL's conditional execution with \gexec
SELECT 'CREATE DATABASE order_management'
WHERE NOT EXISTS (
    SELECT FROM pg_database WHERE datname = 'order_management'
)\gexec

-- Note: \gexec executes the result of the SELECT as a SQL command
-- If database exists, SELECT returns nothing, so nothing is executed
-- If database doesn't exist, SELECT returns 'CREATE DATABASE...', which is then executed