from fastapi import APIRouter, HTTPException, Depends
from typing import List, Optional
import json
from pydantic import BaseModel
from ..database import get_db
from ..models import PageLocalKeyword

router = APIRouter(tags=["page-local-keywords"])

class PageLocalKeywordCreate(BaseModel):
    page_id: str
    keyword: str
    intent: Optional[str] = None
    local_modifier: Optional[str] = None
    competition: Optional[str] = None
    search_volume: Optional[int] = None
    raw_response: Optional[dict] = {}
    kw_vector: Optional[List[float]] = None

class PageLocalKeywordResponse(BaseModel):
    id: str
    page_id: str
    keyword: str
    intent: Optional[str]
    local_modifier: Optional[str]
    competition: Optional[str]
    search_volume: Optional[int]
    raw_response: Optional[dict]
    kw_vector: Optional[List[float]]
    generated_at: str

@router.post("/batch", response_model=dict)
async def upsert_page_local_keywords_batch(
    keywords_data: List[PageLocalKeywordCreate],
    db = Depends(get_db)
):
    """Batch upsert page local keywords"""
    try:
        # Convert to JSONB format for stored procedure
        keywords_json = []
        for keyword in keywords_data:
            keyword_dict = keyword.dict()
            if keyword_dict.get('kw_vector'):
                keyword_dict['kw_vector'] = f"[{','.join(map(str, keyword_dict['kw_vector']))}]"
            keywords_json.append(keyword_dict)
        
        result = await db.execute_stored_procedure(
            "upsert_page_local_keywords_batch",
            json.dumps(keywords_json)
        )
        
        return {"message": f"Successfully processed keywords", "count": result}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/{page_id}", response_model=List[PageLocalKeywordResponse])
async def get_page_local_keywords(page_id: str, db = Depends(get_db)):
    """Get page local keywords by page_id"""
    try:
        result = await db.fetch_stored_procedure("get_page_local_keywords", page_id)
        
        keywords = []
        for row in result:
            keyword = PageLocalKeywordResponse(
                id=str(row.get('id')),
                page_id=str(row.get('page_id')),
                keyword=row.get('keyword'),
                intent=row.get('intent'),
                local_modifier=row.get('local_modifier'),
                competition=row.get('competition'),
                search_volume=row.get('search_volume'),
                raw_response=row.get('raw_response'),
                kw_vector=row.get('kw_vector'),
                generated_at=row.get('generated_at')
            )
            keywords.append(keyword)
        
        return keywords
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/{page_id}")
async def delete_page_local_keywords(page_id: str, db = Depends(get_db)):
    """Delete all page local keywords for a page"""
    try:
        await db.execute_query(
            "DELETE FROM page_local_keywords WHERE page_id = $1",
            [page_id]
        )
        return {"message": f"Deleted keywords for page {page_id}"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e)) 