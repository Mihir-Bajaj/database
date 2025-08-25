from fastapi import APIRouter, HTTPException, Depends
from typing import List, Optional
from pydantic import BaseModel
from ..database import get_db
import json

router = APIRouter(tags=["page-metrics"])

class PageMetricCreate(BaseModel):
    page_id: str
    seo_score: Optional[float] = None
    checks: Optional[dict] = None
    lcp: Optional[float] = None
    cls: Optional[float] = None
    fid: Optional[float] = None
    page_type: Optional[str] = None
    ctr: Optional[float] = None
    impressions: Optional[int] = None
    bounce_rate: Optional[float] = None
    dfs_captured_at: Optional[str] = None
    ga_captured_at: Optional[str] = None
    domain: Optional[str] = None

class PageMetricResponse(BaseModel):
    id: str
    page_id: str
    seo_score: float
    checks: dict
    lcp: float
    cls: float
    fid: float
    page_type: str
    ctr: float
    impressions: int
    bounce_rate: float
    dfs_captured_at: str
    ga_captured_at: str
    domain: str
    created_at: str

class PageWithHighImpressions(BaseModel):
    id: str
    url: str
    page_type: str
    clean_text: str
    summary_vec: Optional[List[float]]
    impressions: int

@router.post("/ga-batch", response_model=dict)
async def update_page_metrics_ga_batch(
    metrics_data: List[PageMetricCreate],
    db = Depends(get_db)
):
    """Batch update page metrics with GA/GSC data"""
    try:
        # Convert to format expected by stored procedure - ONLY GA fields
        metrics = []
        for metric in metrics_data:
            metric_dict = {
                "page_id": metric.page_id,
                "ctr": metric.ctr,
                "impressions": metric.impressions,
                "bounce_rate": metric.bounce_rate,
                "ga_captured_at": metric.ga_captured_at,
                "page_type": metric.page_type,
                "domain": metric.domain
                # DFS fields intentionally omitted - will be NULL in database
            }
            # Remove None values to let the stored procedure handle defaults
            metric_dict = {k: v for k, v in metric_dict.items() if v is not None}
            metrics.append(metric_dict)
        
        result = await db.fetch_stored_procedure("upsert_page_metrics_ga_batch", json.dumps(metrics))
        
        return {"message": f"Successfully processed GA metrics", "count": len(metrics)}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/clear-ga-timestamps", response_model=dict)
async def clear_ga_timestamps(db = Depends(get_db)):
    """Clear ga_captured_at timestamps for testing"""
    try:
        query = "UPDATE page_metrics SET ga_captured_at = NULL"
        await db.execute_query(query)
        return {"message": "Cleared all ga_captured_at timestamps"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/dfs-batch", response_model=dict)
async def update_page_metrics_dfs_batch(
    metrics_data: List[PageMetricCreate],
    db = Depends(get_db)
):
    """Batch update page metrics with DFS data"""
    try:
        # Convert to format expected by stored procedure - ONLY DFS fields
        metrics = []
        for metric in metrics_data:
            metric_dict = {
                "page_id": metric.page_id,
                "seo_score": metric.seo_score,
                "checks": metric.checks,
                "lcp": metric.lcp,
                "cls": metric.cls,
                "fid": metric.fid,
                "page_type": metric.page_type,
                "dfs_captured_at": metric.dfs_captured_at,
                "domain": metric.domain
                # GA fields intentionally omitted - will be NULL in database
            }
            # Remove None values to let the stored procedure handle defaults
            metric_dict = {k: v for k, v in metric_dict.items() if v is not None}
            metrics.append(metric_dict)
        
        result = await db.fetch_stored_procedure("upsert_page_metrics_dfs_batch", json.dumps(metrics))
        
        return {"message": f"Successfully processed DFS metrics", "count": len(metrics)}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/batch", response_model=dict)
async def upsert_page_metrics_batch(
    metrics_data: List[PageMetricCreate],
    db = Depends(get_db)
):
    """Batch upsert page metrics"""
    try:
        # Convert to format expected by stored procedure
        metrics = []
        for metric in metrics_data:
            metrics.append({
                "page_id": metric.page_id,
                "seo_score": metric.seo_score,
                "checks": metric.checks,
                "lcp": metric.lcp,
                "cls": metric.cls,
                "fid": metric.fid,
                "page_type": metric.page_type,
                "ctr": metric.ctr,
                "impressions": metric.impressions,
                "bounce_rate": metric.bounce_rate,
                "dfs_captured_at": metric.dfs_captured_at,
                "ga_captured_at": metric.ga_captured_at,
                "domain": metric.domain
            })
        
        result = await db.fetch_stored_procedure("upsert_page_metrics_batch", json.dumps(metrics))
        
        return {"message": f"Successfully processed metrics", "count": len(metrics)}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/batch-by-page-id", response_model=dict)
async def upsert_page_metrics_by_page_id_batch(
    metrics_data: List[PageMetricCreate],
    db = Depends(get_db)
):
    """Batch upsert page metrics by page_id (handles both DFS and GA fields)"""
    try:
        # Convert to format expected by stored procedure
        metrics = []
        for metric in metrics_data:
            metrics.append({
                "page_id": metric.page_id,
                "seo_score": metric.seo_score,
                "checks": metric.checks,
                "lcp": metric.lcp,
                "cls": metric.cls,
                "fid": metric.fid,
                "page_type": metric.page_type,
                "ctr": metric.ctr,
                "impressions": metric.impressions,
                "bounce_rate": metric.bounce_rate,
                "dfs_captured_at": metric.dfs_captured_at,
                "ga_captured_at": metric.ga_captured_at,
                "domain": metric.domain
            })
        
        result = await db.fetch_stored_procedure("upsert_page_metrics_by_page_id_batch", json.dumps(metrics))
        
        return {"message": f"Successfully processed metrics by page_id", "count": len(metrics)}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/high-impressions", response_model=List[PageWithHighImpressions])
async def get_pages_with_high_impressions(
    impressions_threshold: int = 100,
    page_types: Optional[List[str]] = None,
    days_threshold: int = 30,
    db = Depends(get_db)
):
    """Get pages with high impressions for keyword planning"""
    try:
        # Use the correct relationship between pages and page_metrics
        query = f"""
        SELECT p.id, p.url, p.page_type, p.clean_text, p.summary_vec, pm.impressions
        FROM pages p
        JOIN page_metrics pm ON p.id = pm.page_id
        WHERE pm.impressions > {impressions_threshold}
        """
        
        if page_types:
            types_str = "','".join(page_types)
            query += f" AND p.page_type IN ('{types_str}')"
        
        result = await db.execute_query(query)
        
        pages = []
        for row in result:
            page = PageWithHighImpressions(
                id=str(row.get('id')),
                url=row.get('url'),
                page_type=row.get('page_type'),
                clean_text=row.get('clean_text'),
                summary_vec=row.get('summary_vec'),
                impressions=row.get('impressions')
            )
            pages.append(page)
        
        return pages
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/{page_id}", response_model=List[PageMetricResponse])
async def get_page_metrics(page_id: str, db = Depends(get_db)):
    """Get page metrics by page_id"""
    try:
        result = await db.fetch_stored_procedure("get_page_metrics", page_id)
        
        metrics = []
        for row in result:
            metric = PageMetricResponse(
                id=str(row.get('id')),
                page_id=str(row.get('page_id')),
                seo_score=row.get('seo_score'),
                checks=row.get('checks', {}),
                lcp=row.get('lcp'),
                cls=row.get('cls'),
                fid=row.get('fid'),
                page_type=row.get('page_type'),
                ctr=row.get('ctr'),
                impressions=row.get('impressions'),
                bounce_rate=row.get('bounce_rate'),
                dfs_captured_at=row.get('dfs_captured_at'),
                ga_captured_at=row.get('ga_captured_at'),
                domain=row.get('domain'),
                created_at=row.get('created_at')
            )
            metrics.append(metric)
        
        return metrics
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/{page_id}")
async def delete_page_metrics(page_id: str, db = Depends(get_db)):
    """Delete page metrics by page_id"""
    try:
        await db.execute_query(f"DELETE FROM page_metrics WHERE page_id = '{page_id}'")
        return {"message": f"Deleted metrics for page {page_id}"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/check/{page_id}")
async def check_page_metrics(page_id: str, db = Depends(get_db)):
    """Check if page metrics exist for a page_id"""
    try:
        result = await db.execute_query(f"SELECT COUNT(*) as count FROM page_metrics WHERE page_id = '{page_id}'")
        count = result[0]['count'] if result else 0
        return {"page_id": page_id, "metrics_count": count, "has_metrics": count > 0}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/details/{page_id}")
async def get_page_metrics_details(page_id: str, db = Depends(get_db)):
    """Get detailed page metrics for a page_id"""
    try:
        result = await db.execute_query(f"""
            SELECT 
                seo_score, ctr, impressions, bounce_rate, 
                dfs_captured_at, ga_captured_at, page_type,
                lcp, cls, fid
            FROM page_metrics 
            WHERE page_id = '{page_id}' 
            ORDER BY created_at DESC 
            LIMIT 1
        """)
        
        if result:
            metrics = result[0]
            return {
                "page_id": page_id,
                "seo_score": metrics.get('seo_score'),
                "ctr": metrics.get('ctr'),
                "impressions": metrics.get('impressions'),
                "bounce_rate": metrics.get('bounce_rate'),
                "dfs_captured_at": metrics.get('dfs_captured_at'),
                "ga_captured_at": metrics.get('ga_captured_at'),
                "page_type": metrics.get('page_type'),
                "lcp": metrics.get('lcp'),
                "cls": metrics.get('cls'),
                "fid": metrics.get('fid')
            }
        else:
            return {"page_id": page_id, "error": "No metrics found"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/latest-id/{page_id}")
async def get_latest_metrics_id(page_id: str, db = Depends(get_db)):
    """Get the latest metrics ID for a page_id"""
    try:
        result = await db.execute_query(f"""
            SELECT id as metrics_id
            FROM page_metrics 
            WHERE page_id = '{page_id}'
            ORDER BY created_at DESC 
            LIMIT 1
        """)
        
        if result and len(result) > 0:
            metrics_id = result[0].get('metrics_id')
            return {"page_id": page_id, "metrics_id": str(metrics_id) if metrics_id else None}
        else:
            return {"page_id": page_id, "metrics_id": None, "error": "No metrics found"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e)) 