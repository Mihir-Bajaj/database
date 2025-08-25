from fastapi import APIRouter, Depends, HTTPException
from typing import List, Dict, Any, Optional
import json
from ..models import APIResponse
from ..database import get_db, Database

router = APIRouter()

@router.post("/batch", response_model=APIResponse)
async def upsert_keywords_batch(
    page_url: str,
    keywords_data: List[Dict[str, Any]],
    db: Database = Depends(get_db)
):
    """Upsert keywords in batch for a page"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            result = await conn.fetchval(
                "SELECT upsert_keywords_batch($1, $2)",
                page_url, json.dumps(keywords_data)
            )
        
        return APIResponse(
            success=True,
            message=f"Successfully processed {result} keywords",
            data={"processed_count": result}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error upserting keywords: {str(e)}")

@router.post("/single", response_model=APIResponse)
async def upsert_keyword(
    page_url: str,
    phrase: str,
    embedding: List[float],
    db: Database = Depends(get_db)
):
    """Upsert a single keyword"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            keyword_id = await conn.fetchval(
                "SELECT upsert_keyword($1, $2, $3)",
                page_url, phrase, embedding
            )
        
        return APIResponse(
            success=True,
            message="Keyword upserted successfully",
            data={"keyword_id": str(keyword_id)}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error upserting keyword: {str(e)}")

@router.get("/{page_id}", response_model=APIResponse)
async def get_keywords_by_page_id(
    page_id: str,
    db: Database = Depends(get_db)
):
    """Get keywords for a specific page"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            rows = await conn.fetch(
                "SELECT * FROM get_keywords_by_page_id($1)",
                page_id
            )
        
        keywords = [dict(row) for row in rows]
        
        return APIResponse(
            success=True,
            data={"keywords": keywords, "count": len(keywords)}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error fetching keywords: {str(e)}")

@router.delete("/{page_id}", response_model=APIResponse)
async def delete_keywords_by_page_id(
    page_id: str,
    db: Database = Depends(get_db)
):
    """Delete all keywords for a specific page"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            deleted_count = await conn.fetchval(
                "SELECT delete_keywords_by_page_id($1)",
                page_id
            )
        
        return APIResponse(
            success=True,
            message=f"Successfully deleted {deleted_count} keywords",
            data={"deleted_count": deleted_count}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error deleting keywords: {str(e)}") 