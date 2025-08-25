from fastapi import APIRouter, HTTPException, Depends
from typing import List, Optional
from pydantic import BaseModel
from ..database import get_db
import json

router = APIRouter(tags=["seo-recommendations"])

class SeoRecommendationCreate(BaseModel):
    page_id: str
    issues: dict
    recommendations: dict

class SeoRecommendationResponse(BaseModel):
    id: str
    page_id: str
    issues: dict
    recommendations: dict
    analyzed_at: str
    created_at: str

class LatestRecommendationWithBaseline(BaseModel):
    url: str
    page_type: str
    issues: dict
    recommendations: dict
    baseline_metrics_id: Optional[str] = None

@router.post("/batch", response_model=dict)
async def upsert_seo_recommendations_batch(
    recommendations_data: List[SeoRecommendationCreate],
    db = Depends(get_db)
):
    """Batch upsert SEO recommendations"""
    try:
        # Convert to JSONB format for stored procedure
        recommendations_json = []
        for rec in recommendations_data:
            rec_dict = rec.dict()
            recommendations_json.append(rec_dict)
        
        result = await db.execute_stored_procedure(
            "upsert_seo_recommendations_batch",
            json.dumps(recommendations_json)
        )
        
        return {"message": f"Successfully processed {len(recommendations_data)} recommendations", "count": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/batch-by-page-id", response_model=dict)
async def upsert_seo_recommendations_by_page_id_batch(
    recommendations_data: List[SeoRecommendationCreate],
    db = Depends(get_db)
):
    """Batch upsert SEO recommendations by page_id (matching original code format)"""
    try:
        # Convert to JSONB format for stored procedure
        recommendations_json = []
        for rec in recommendations_data:
            rec_dict = rec.dict()
            recommendations_json.append(rec_dict)
        
        result = await db.execute_stored_procedure(
            "upsert_seo_recommendations_by_page_id_batch",
            json.dumps(recommendations_json)
        )
        
        return {"message": f"Successfully processed {len(recommendations_data)} recommendations", "count": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/single", response_model=dict)
async def upsert_seo_recommendation(
    recommendation_data: SeoRecommendationCreate,
    db = Depends(get_db)
):
    """Upsert single SEO recommendation"""
    try:
        result = await db.execute_stored_procedure(
            "upsert_seo_recommendation",
            recommendation_data.page_id,
            json.dumps(recommendation_data.issues),
            json.dumps(recommendation_data.recommendations)
        )
        
        return {"message": f"Successfully upserted recommendation for page {recommendation_data.page_id}", "result": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/for-reports", response_model=List[dict])
async def get_recommendations_for_reports(db = Depends(get_db)):
    """Get all SEO recommendations for generating PDF reports"""
    try:
        result = await db.fetch_stored_procedure("get_all_recommendations_for_reports")
        
        recommendations = []
        for row in result:
            # Parse JSON strings to dicts
            issues = row.get('issues', {})
            if isinstance(issues, str):
                try:
                    import json
                    issues = json.loads(issues)
                except:
                    issues = {}
            
            recommendations_data = row.get('recommendations', {})
            if isinstance(recommendations_data, str):
                try:
                    import json
                    recommendations_data = json.loads(recommendations_data)
                except:
                    recommendations_data = {}
            
            recommendation = {
                "url": row.get('url'),
                "page_type": row.get('page_type'),
                "issues": issues,
                "recommendations": recommendations_data,
                "analyzed_at": row.get('analyzed_at').isoformat() if row.get('analyzed_at') else None
            }
            recommendations.append(recommendation)
        
        return recommendations
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/latest-with-baseline", response_model=List[LatestRecommendationWithBaseline])
async def get_latest_recommendations_with_baseline(db = Depends(get_db)):
    """Get latest recommendations with baseline metrics for A/B test planning"""
    try:
        result = await db.fetch_stored_procedure("get_latest_recommendations_with_baseline")
        
        recommendations = []
        for row in result:
            # Parse JSON strings to dicts
            issues = row.get('issues', {})
            if isinstance(issues, str):
                try:
                    import json
                    issues = json.loads(issues)
                except:
                    issues = {}
            
            recommendations_data = row.get('recommendations', {})
            if isinstance(recommendations_data, str):
                try:
                    import json
                    recommendations_data = json.loads(recommendations_data)
                except:
                    recommendations_data = {}
            
            recommendation = LatestRecommendationWithBaseline(
                url=row.get('url'),
                page_type=row.get('page_type'),
                issues=issues,
                recommendations=recommendations_data,
                baseline_metrics_id=str(row.get('baseline_metrics_id')) if row.get('baseline_metrics_id') else None
            )
            recommendations.append(recommendation)
        
        return recommendations
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/{page_id}", response_model=Optional[SeoRecommendationResponse])
async def get_seo_recommendation(page_id: str, db = Depends(get_db)):
    """Get SEO recommendation by page_id"""
    try:
        result = await db.fetch_stored_procedure("get_seo_recommendation", page_id)
        
        if not result or not result[0]:
            return None
        
        row = result[0]
        recommendation = SeoRecommendationResponse(
            id=str(row.get('id')),
            page_id=str(row.get('page_id')),
            issues=row.get('issues', {}),
            recommendations=row.get('recommendations', {}),
            analyzed_at=row.get('analyzed_at'),
            created_at=row.get('created_at')
        )
        
        return recommendation
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/{page_id}")
async def delete_seo_recommendation(page_id: str, db = Depends(get_db)):
    """Delete SEO recommendation by page_id"""
    try:
        await db.execute_query(f"DELETE FROM seo_recommendations WHERE page_id = '{page_id}'")
        return {"message": f"Deleted recommendation for page {page_id}"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e)) 