from fastapi import APIRouter, Depends, HTTPException
from typing import List, Dict, Any, Optional
import json
from ..models import APIResponse
from ..database import get_db, Database

router = APIRouter()

@router.post("/batch", response_model=APIResponse)
async def upsert_tone_metrics_batch(
    metrics_data: List[Dict[str, Any]],
    db: Database = Depends(get_db)
):
    """Upsert tone metrics in batch"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            result = await conn.fetchval(
                "SELECT upsert_tone_metrics_batch($1)",
                json.dumps(metrics_data)
            )
        
        return APIResponse(
            success=True,
            message=f"Successfully processed {result} tone metrics",
            data={"processed_count": result}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error upserting tone metrics: {str(e)}")

@router.post("/single", response_model=APIResponse)
async def upsert_tone_metrics(
    page_url: str,
    sentiment_compound: float,
    sentiment_positive: float,
    sentiment_negative: float,
    sentiment_neutral: float,
    tone_vector: List[float],
    smog_readability_index: float,
    automated_readability_index: float,
    dale_chall_readability_index: float,
    flesch_kincaid_readability_index: float,
    db: Database = Depends(get_db)
):
    """Upsert a single tone metric"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            tone_id = await conn.fetchval(
                "SELECT upsert_tone_metrics($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)",
                page_url, sentiment_compound, sentiment_positive, sentiment_negative, sentiment_neutral,
                tone_vector, smog_readability_index, automated_readability_index, dale_chall_readability_index, flesch_kincaid_readability_index
            )
        
        return APIResponse(
            success=True,
            message="Tone metrics upserted successfully",
            data={"tone_id": str(tone_id)}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error upserting tone metrics: {str(e)}")

@router.get("/{page_url:path}", response_model=APIResponse)
async def get_tone_metrics_by_url(
    page_url: str,
    db: Database = Depends(get_db)
):
    """Get tone metrics for a specific page URL"""
    try:
        decoded_url = page_url.replace("%2F", "/").replace("%3A", ":")
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            rows = await conn.fetch(
                "SELECT * FROM get_tone_metrics_by_url($1)",
                decoded_url
            )
        
        metrics = [dict(row) for row in rows]
        
        return APIResponse(
            success=True,
            data={"metrics": metrics, "count": len(metrics)}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error fetching tone metrics: {str(e)}")

@router.delete("/{page_id}", response_model=APIResponse)
async def delete_tone_metrics_by_page_id(
    page_id: str,
    db: Database = Depends(get_db)
):
    """Delete all tone metrics for a specific page"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            deleted_count = await conn.fetchval(
                "SELECT delete_tone_metrics_by_page_id($1)",
                page_id
            )
        
        return APIResponse(
            success=True,
            message=f"Successfully deleted {deleted_count} tone metrics",
            data={"deleted_count": deleted_count}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error deleting tone metrics: {str(e)}") 