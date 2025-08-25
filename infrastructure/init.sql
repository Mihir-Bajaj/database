-- Initialize PostgreSQL with pgvector extension
-- This runs in the default postgres database, but we need it in the rag database
-- The extension will be available for all databases
CREATE EXTENSION IF NOT EXISTS vector; 