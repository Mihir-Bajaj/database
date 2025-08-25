from fastapi import APIRouter, HTTPException, Depends
from typing import Optional
import json
from pydantic import BaseModel
from ..database import get_db
from ..models import PageLocalPlan

router = APIRouter(tags=["page-local-plans"])

class PageLocalPlanCreate(BaseModel):
    page_id: str
    plan_json: dict

class PageLocalPlanResponse(BaseModel):
    id: str
    page_id: str
    plan_json: dict
    generated_at: str
    created_at: str

@router.post("/", response_model=dict)
async def upsert_page_local_plan(
    plan_data: PageLocalPlanCreate,
    db = Depends(get_db)
):
    """Upsert page local plan"""
    try:
        result = await db.execute_stored_procedure(
            "upsert_page_local_plan",
            plan_data.page_id,
            json.dumps(plan_data.plan_json)
        )
        
        return {"message": f"Successfully upserted plan for page {plan_data.page_id}", "result": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/{page_id}", response_model=Optional[PageLocalPlanResponse])
async def get_page_local_plan(page_id: str, db = Depends(get_db)):
    """Get page local plan by page_id"""
    try:
        result = await db.fetch_stored_procedure("get_page_local_plan", page_id)
        
        if not result:
            return None
        
        row = result[0]
        plan = PageLocalPlanResponse(
            id=str(row.get('id')),
            page_id=str(row.get('page_id')),
            plan_json=row.get('plan_json'),
            generated_at=row.get('generated_at'),
            created_at=row.get('created_at')
        )
        
        return plan
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/{page_id}")
async def delete_page_local_plan(page_id: str, db = Depends(get_db)):
    """Delete page local plan for a page"""
    try:
        await db.execute_query(
            "DELETE FROM page_local_plans WHERE page_id = $1",
            [page_id]
        )
        return {"message": f"Deleted plan for page {page_id}"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e)) 