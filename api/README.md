# Database API Service (FastAPI)

A FastAPI service that provides a clean interface to database operations using SQL files and native pgvector support.

## Features

- **FastAPI** with async/await support
- **SQL Files** - All queries stored in separate SQL files
- **Native pgvector** support for vector operations
- **Pydantic** models for type safety and validation
- **asyncpg** for high-performance PostgreSQL connections
- **Auto-generated API docs** with OpenAPI/Swagger
- **CORS support** for frontend integration

## Quick Start

1. **Install dependencies**:
   ```bash
   pip install -r requirements.txt
   ```

2. **Set up environment**:
   ```bash
   cp .env.example .env
   # Edit .env with your database configuration
   ```

3. **Start development server**:
   ```bash
   uvicorn app.main:app --reload --host 0.0.0.0 --port 3001
   ```

4. **View API docs**:
   - Swagger UI: http://localhost:3001/docs
   - ReDoc: http://localhost:3001/redoc

## API Endpoints

### Pages
- `GET /api/pages` - Get paginated pages
- `GET /api/pages/{url}` - Get page by URL
- `POST /api/pages` - Create new page
- `PUT /api/pages/{url}` - Update page

### Vectors
- `POST /api/vectors/embed` - Store embeddings
- `GET /api/vectors/search` - Search similar pages
- `GET /api/vectors/chunks/{page_id}` - Get chunks for page

### Health
- `GET /health` - Health check

## SQL Files Structure

```
sql/
├── pages/
│   ├── get_pages_paginated.sql
│   ├── get_page_by_url.sql
│   ├── create_page.sql
│   └── update_page.sql
├── vectors/
│   ├── store_embeddings.sql
│   └── search_similar.sql
└── chunks/
    ├── get_chunks_by_page.sql
    └── insert_chunk.sql
```

## Docker

Build and run with Docker:

```bash
docker build -t database-api .
docker run -p 3001:3001 database-api
```

## Environment Variables

- `DB_HOST` - Database host (default: localhost)
- `DB_PORT` - Database port (default: 5432)
- `DB_NAME` - Database name (default: rag)
- `DB_USER` - Database user (default: postgres)
- `DB_PASSWORD` - Database password (default: postgres)
- `ALLOWED_ORIGINS` - CORS allowed origins (comma-separated)

## Vector Operations

The API supports native pgvector operations:
- **Cosine similarity** using `<=>` operator
- **Vector storage** with proper typing
- **Similarity search** with configurable limits 