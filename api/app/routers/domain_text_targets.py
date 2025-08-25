from fastapi import APIRouter, Depends, HTTPException
from typing import List, Dict, Any, Optional
import json
from ..models import APIResponse
from ..database import get_db, Database

router = APIRouter()

@router.post("/batch", response_model=APIResponse)
async def upsert_domain_text_targets_batch(
    targets_data: List[Dict[str, Any]],
    db: Database = Depends(get_db)
):
    """Upsert domain text targets in batch"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            result = await conn.fetchval(
                "SELECT upsert_domain_text_targets_batch($1)",
                json.dumps(targets_data)
            )
        
        return APIResponse(
            success=True,
            message=f"Successfully processed {result} domain text targets",
            data={"processed_count": result}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error upserting domain text targets: {str(e)}")

@router.post("/single", response_model=APIResponse)
async def upsert_domain_text_target(
    domain_name: str,
    easy_floor: float,
    smooth_floor: float,
    needs_simplification_floor: float,
    sentiment_min: float,
    sentiment_max: float,
    db: Database = Depends(get_db)
):
    """Upsert a single domain text target"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            target_id = await conn.fetchval(
                "SELECT upsert_domain_text_target($1, $2, $3, $4, $5, $6)",
                domain_name, easy_floor, smooth_floor, needs_simplification_floor, sentiment_min, sentiment_max
            )
        
        return APIResponse(
            success=True,
            message="Domain text target upserted successfully",
            data={"target_id": str(target_id)}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error upserting domain text target: {str(e)}")

@router.get("/{domain_name}", response_model=APIResponse)
async def get_domain_text_target(
    domain_name: str,
    db: Database = Depends(get_db)
):
    """Get domain text target for a specific domain"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            rows = await conn.fetch(
                "SELECT * FROM get_domain_text_target($1)",
                domain_name
            )
        
        targets = [dict(row) for row in rows]
        
        return APIResponse(
            success=True,
            data={"targets": targets, "count": len(targets)}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error fetching domain text target: {str(e)}")

@router.delete("/{domain_name}", response_model=APIResponse)
async def delete_domain_text_target(
    domain_name: str,
    db: Database = Depends(get_db)
):
    """Delete domain text target for a specific domain"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            deleted = await conn.fetchval(
                "SELECT delete_domain_text_target($1)",
                domain_name
            )
        
        return APIResponse(
            success=True,
            message=f"Domain text target {'deleted' if deleted else 'not found'}",
            data={"deleted": deleted}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error deleting domain text target: {str(e)}") 