from fastapi import APIRouter, Depends, HTTPException
from typing import List, Dict, Any, Optional
import json
from ..models import APIResponse
from ..database import get_db, Database

router = APIRouter()

@router.post("/batch", response_model=APIResponse)
async def upsert_chunks_batch(
    page_url: str,
    chunks_data: List[Dict[str, Any]],
    db: Database = Depends(get_db)
):
    """Upsert chunks in batch for a page"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            result = await conn.fetchval(
                "SELECT upsert_chunks_batch($1, $2)",
                page_url, json.dumps(chunks_data)
            )
        
        return APIResponse(
            success=True,
            message=f"Successfully processed {result} chunks",
            data={"processed_count": result}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error upserting chunks: {str(e)}")

@router.post("/single", response_model=APIResponse)
async def upsert_chunk(
    page_url: str,
    chunk_index: int,
    chunk_text: str,
    chunk_vector: List[float],
    db: Database = Depends(get_db)
):
    """Upsert a single chunk"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            chunk_id = await conn.fetchval(
                "SELECT upsert_chunk($1, $2, $3, $4)",
                page_url, chunk_index, chunk_text, chunk_vector
            )
        
        return APIResponse(
            success=True,
            message="Chunk upserted successfully",
            data={"chunk_id": str(chunk_id)}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error upserting chunk: {str(e)}")

@router.get("/{page_id}", response_model=APIResponse)
async def get_chunks_by_page_id(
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
            data={"chunks": chunks, "count": len(chunks)}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error fetching chunks: {str(e)}")

@router.delete("/{page_id}", response_model=APIResponse)
async def delete_chunks_by_page_id(
    page_id: str,
    db: Database = Depends(get_db)
):
    """Delete all chunks for a specific page"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            deleted_count = await conn.fetchval(
                "SELECT delete_chunks_by_page_id($1)",
                page_id
            )
        
        return APIResponse(
            success=True,
            message=f"Successfully deleted {deleted_count} chunks",
            data={"deleted_count": deleted_count}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error deleting chunks: {str(e)}") 