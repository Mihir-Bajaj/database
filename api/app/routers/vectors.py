from fastapi import APIRouter, Depends, HTTPException
from typing import List, Dict, Any
from ..models import EmbeddingRequest, SearchRequest, APIResponse
from ..database import get_db, Database

router = APIRouter()

@router.post("/embed", response_model=APIResponse)
async def store_embeddings(
    request: EmbeddingRequest,
    db: Database = Depends(get_db)
):
    """Store embeddings for a page and its chunks"""
    try:
        # Start transaction
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            async with conn.transaction():
                # Update page with summary vector
                vector_str = '[' + ','.join(map(str, request.page_vector)) + ']'
                await conn.execute(
                    "UPDATE pages SET summary_vec = $2::vector, embedded_at = NOW() WHERE url = $1",
                    request.url, vector_str
                )
                
                # Delete existing chunks
                await conn.execute(
                    "DELETE FROM chunks WHERE page_id = (SELECT id FROM pages WHERE url = $1)",
                    request.url
                )
                
                # Insert new chunks
                for i, chunk in enumerate(request.chunks):
                    chunk_vector_str = '[' + ','.join(map(str, chunk.get('vector', []))) + ']'
                    await conn.execute(
                        "INSERT INTO chunks (page_id, chunk_index, text, vec) VALUES ((SELECT id FROM pages WHERE url = $1), $2, $3, $4::vector)",
                        request.url, i, chunk.get('text', ''), chunk_vector_str
                    )
        
        return APIResponse(
            success=True,
            message="Embeddings stored successfully",
            data={
                "url": request.url,
                "chunks_count": len(request.chunks)
            }
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error storing embeddings: {str(e)}")

@router.post("/search", response_model=APIResponse)
async def search_similar_post(
    request: SearchRequest,
    db: Database = Depends(get_db)
):
    """Search for similar pages using vector similarity (POST)"""
    try:
        # Convert list to string format for PostgreSQL
        vector_str = '[' + ','.join(map(str, request.vector)) + ']'
        
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            rows = await conn.fetch(
                "SELECT p.*, (p.summary_vec <=> $1::vector(1024)) as similarity FROM pages p WHERE p.summary_vec IS NOT NULL ORDER BY similarity LIMIT $2",
                vector_str, request.limit
            )
        
        # Convert rows to dicts for response
        pages = [dict(row) for row in rows]
        
        return APIResponse(
            success=True,
            data={
                "pages": pages,
                "count": len(pages)
            }
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error searching similar pages: {str(e)}")

@router.get("/search", response_model=APIResponse)
async def search_similar(
    vector: List[float],
    limit: int = 10,
    db: Database = Depends(get_db)
):
    """Search for similar pages using vector similarity (GET)"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            rows = await conn.fetch(
                "SELECT p.*, (p.summary_vec <=> $1) as similarity FROM pages p WHERE p.summary_vec IS NOT NULL ORDER BY similarity LIMIT $2",
                vector, limit
            )
        
        # Convert rows to dicts for response
        pages = [dict(row) for row in rows]
        
        return APIResponse(
            success=True,
            data={
                "pages": pages,
                "count": len(pages)
            }
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error searching similar pages: {str(e)}")

@router.get("/chunks/{page_id}", response_model=APIResponse)
async def get_chunks_by_page(
    page_id: str,
    db: Database = Depends(get_db)
):
    """Get chunks for a specific page"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            rows = await conn.fetch(
                "SELECT * FROM get_chunks_by_page_id($1)",
                page_id
            )
        
        chunks = [dict(row) for row in rows]
        
        return APIResponse(
            success=True,
            data={
                "chunks": chunks,
                "count": len(chunks)
            }
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error fetching chunks: {str(e)}") 