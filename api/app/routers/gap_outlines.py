from fastapi import APIRouter, HTTPException, Depends
from typing import List, Optional
from pydantic import BaseModel
from ..database import get_db
from ..models import GapOutlines
import json

router = APIRouter(tags=["gap-outlines"])

class GapOutlineCreate(BaseModel):
    page_id: str
    keyword: str
    intent: str
    local_modifier: str
    competition: str
    search_volume: int
    raw_response: Optional[dict] = {}

class GapOutlineResponse(BaseModel):
    id: str
    page_id: str
    keyword: str
    intent: str
    local_modifier: str
    competition: str
    search_volume: int
    raw_response: Optional[dict]
    generated_at: str
    created_at: str

class GapLinkFromPlan(BaseModel):
    page_id: str
    plan_json: dict
    gap_links: Optional[list]

@router.post("/batch", response_model=dict)
async def upsert_gap_outlines_batch(
    outlines_data: List[GapOutlineCreate],
    db = Depends(get_db)
):
    """Batch upsert gap outlines"""
    try:
        # Convert to JSONB format for stored procedure
        outlines_json = []
        for outline in outlines_data:
            outline_dict = outline.dict()
            outlines_json.append(outline_dict)
        
        result = await db.execute_stored_procedure(
            "upsert_gap_outlines_batch",
            json.dumps(outlines_json)
        )
        
        return {"message": f"Successfully processed {len(outlines_data)} gap outlines", "count": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/single", response_model=dict)
async def upsert_gap_outline(
    outline_data: GapOutlineCreate,
    db = Depends(get_db)
):
    """Upsert single gap outline"""
    try:
        result = await db.execute_stored_procedure(
            "upsert_gap_outline",
            outline_data.page_id,
            outline_data.keyword,
            outline_data.intent,
            outline_data.local_modifier,
            outline_data.competition,
            outline_data.search_volume,
            json.dumps(outline_data.raw_response)
        )
        
        return {"message": f"Successfully upserted gap outline for page {outline_data.page_id}", "result": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/from-plans", response_model=List[GapLinkFromPlan])
async def get_gap_links_from_plans(db = Depends(get_db)):
    """Get gap links from page local plans for blog pages"""
    try:
        result = await db.fetch_stored_procedure("get_gap_links_from_plans")
        
        gap_links = []
        for row in result:
            # Parse JSON strings if they're strings
            plan_json = row.get('plan_json')
            if isinstance(plan_json, str):
                plan_json = json.loads(plan_json)
            
            gap_links_data = row.get('gap_links')
            if isinstance(gap_links_data, str):
                gap_links_data = json.loads(gap_links_data)
            
            gap_link = GapLinkFromPlan(
                page_id=str(row.get('page_id')),
                plan_json=plan_json,
                gap_links=gap_links_data
            )
            gap_links.append(gap_link)
        
        return gap_links
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/{page_id}", response_model=List[GapOutlineResponse])
async def get_gap_outlines_by_page_id(page_id: str, db = Depends(get_db)):
    """Get gap outlines by page_id"""
    try:
        result = await db.fetch_stored_procedure("get_gap_outlines_by_page_id", page_id)
        
        outlines = []
        for row in result:
            outline = GapOutlineResponse(
                id=str(row.get('id')),
                page_id=str(row.get('page_id')),
                keyword=row.get('keyword'),
                intent=row.get('intent'),
                local_modifier=row.get('local_modifier'),
                competition=row.get('competition'),
                search_volume=row.get('search_volume'),
                raw_response=row.get('raw_response'),
                generated_at=row.get('generated_at'),
                created_at=row.get('created_at')
            )
            outlines.append(outline)
        
        return outlines
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/{page_id}")
async def delete_gap_outlines_by_page_id(page_id: str, db = Depends(get_db)):
    """Delete gap outlines by page_id"""
    try:
        await db.execute_query(
            "DELETE FROM gap_outlines WHERE page_id = $1",
            [page_id]
        )
        return {"message": f"Deleted gap outlines for page {page_id}"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e)) 