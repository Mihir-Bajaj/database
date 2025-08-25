from fastapi import APIRouter, Depends, Query, HTTPException
from typing import Optional, List, Dict, Any
from ..database import get_db, Database
import json

router = APIRouter()

# ──────────────────────────────────────────────────────────────────────────────
# Dashboard Endpoints
# ──────────────────────────────────────────────────────────────────────────────

@router.get("/dashboard/summary")
async def get_dashboard_summary(
    weeks_back: Optional[int] = Query(None, description="Number of weeks back to analyze (e.g., 12 for last 12 weeks)"),
    db: Database = Depends(get_db)
):
    """
    Get dashboard summary data including KPIs, traffic trends, and issue breakdown.
    Uses the get_dashboard_summary stored procedure.
    """
    try:
        # Call the stored procedure with optional weeks_back parameter
        if weeks_back is not None:
            result = await db.execute_stored_procedure("get_dashboard_summary", weeks_back)
        else:
            result = await db.execute_stored_procedure("get_dashboard_summary")
        
        # The stored procedure returns JSONB, so we need to parse it
        if isinstance(result, str):
            return json.loads(result)
        return result
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to get dashboard summary: {str(e)}")

# ──────────────────────────────────────────────────────────────────────────────
# Keywords Endpoints
# ──────────────────────────────────────────────────────────────────────────────

@router.get("/keywords/targets")
async def get_keyword_targets(
    page_urls: Optional[List[str]] = Query(None, description="Filter by page URLs"),
    intent: Optional[List[str]] = Query(None, description="Filter by intent (Info, Trans, Nav)"),
    competition: Optional[List[str]] = Query(None, description="Filter by competition level (Low, Medium, High)"),
    sv_min: Optional[int] = Query(None, description="Minimum search volume"),
    sv_max: Optional[int] = Query(None, description="Maximum search volume"),
    search: Optional[str] = Query(None, description="Search across keyword, page, title"),
    order: Optional[str] = Query("search_volume", description="Order by: search_volume, competition, intent"),
    limit: Optional[int] = Query(2000, description="Limit results"),
    offset: Optional[int] = Query(0, description="Offset for pagination"),
    db: Database = Depends(get_db)
):
    """
    Get keyword targets with filtering and pagination.
    Uses the get_keyword_targets stored procedure.
    """
    try:
        # Convert list parameters to arrays for PostgreSQL
        page_urls_array = page_urls if page_urls else None
        intent_array = intent if intent else None
        competition_array = competition if competition else None
        
        result = await db.execute_stored_procedure(
            "get_keyword_targets",
            page_urls_array,
            intent_array,
            competition_array,
            sv_min,
            sv_max,
            search,
            order,
            limit,
            offset
        )
        
        # Parse JSONB result
        if isinstance(result, str):
            return json.loads(result)
        return result
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to get keyword targets: {str(e)}")

# ──────────────────────────────────────────────────────────────────────────────
# Tests Endpoints
# ──────────────────────────────────────────────────────────────────────────────

@router.get("/tests/dataset")
async def get_seo_tests_dataset(
    issues: Optional[List[str]] = Query(None, description="Filter by issues"),
    page_types: Optional[List[str]] = Query(None, description="Filter by page types"),
    tracks: Optional[List[str]] = Query(None, description="Filter by tracks (A, B, C)"),
    kind: Optional[str] = Query(None, description="Filter by kind: ab, singleton, or null for all"),
    search: Optional[str] = Query(None, description="Search across URL, issue, recommendation"),
    order: Optional[str] = Query("urgency", description="Order by: urgency, ttf, issue"),
    limit: Optional[int] = Query(2000, description="Limit results"),
    offset: Optional[int] = Query(0, description="Offset for pagination"),
    db: Database = Depends(get_db)
):
    """
    Get SEO tests dataset with filtering and pagination.
    Uses the get_seo_tests_dataset stored procedure.
    """
    try:
        # Convert list parameters to arrays for PostgreSQL
        issues_array = issues if issues else None
        page_types_array = page_types if page_types else None
        tracks_array = tracks if tracks else None
        
        result = await db.execute_stored_procedure(
            "get_seo_tests_dataset",
            issues_array,
            page_types_array,
            tracks_array,
            kind,
            search,
            order,
            limit,
            offset
        )
        
        # Parse JSONB result
        if isinstance(result, str):
            return json.loads(result)
        return result
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to get SEO tests dataset: {str(e)}")

# ──────────────────────────────────────────────────────────────────────────────
# Content Plans Endpoints
# ──────────────────────────────────────────────────────────────────────────────

@router.get("/content-plans")
async def get_content_plans(
    page_ids: Optional[List[str]] = Query(None, description="Filter by page IDs"),
    page_type: Optional[str] = Query(None, description="Filter by page type"),
    updated_since: Optional[str] = Query(None, description="Only plans updated after this timestamp"),
    search: Optional[str] = Query(None, description="Search across title, URL, plan content"),
    latest_only: Optional[bool] = Query(True, description="Keep only newest plan per page"),
    limit: Optional[int] = Query(200, description="Limit results"),
    offset: Optional[int] = Query(0, description="Offset for pagination"),
    db: Database = Depends(get_db)
):
    """
    Get content plans with filtering and pagination.
    Uses the get_content_plans stored procedure.
    """
    try:
        # Convert list parameters to arrays for PostgreSQL
        page_ids_array = page_ids if page_ids else None
        
        result = await db.execute_stored_procedure(
            "get_content_plans",
            page_ids_array,
            page_type,
            updated_since,
            search,
            latest_only,
            limit,
            offset
        )
        
        # Parse JSONB result
        if isinstance(result, str):
            return json.loads(result)
        return result
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Failed to get content plans: {str(e)}")

# ──────────────────────────────────────────────────────────────────────────────
# Health Check for Frontend Endpoints
# ──────────────────────────────────────────────────────────────────────────────

@router.get("/health")
async def frontend_health_check():
    """
    Health check for frontend endpoints
    """
    return {
        "success": True,
        "message": "Frontend API endpoints are available",
        "endpoints": [
            "/api/frontend/dashboard/summary",
            "/api/frontend/keywords/targets", 
            "/api/frontend/tests/dataset",
            "/api/frontend/content-plans"
        ]
    }
