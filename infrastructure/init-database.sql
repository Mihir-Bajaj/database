-- Complete database initialization script
-- This script runs everything in the correct order

-- 1. Enable pgvector extension
CREATE EXTENSION IF NOT EXISTS vector;

-- 2. Create the schema (tables)
\i /docker-entrypoint-initdb.d/schema.sql

-- 3. Load all stored procedures
\i /docker-entrypoint-initdb.d/init-stored-procedures.sql 