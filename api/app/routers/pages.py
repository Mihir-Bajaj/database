from fastapi import APIRouter, HTTPException, Depends
from typing import List, Optional
from pydantic import BaseModel
from ..database import get_db
import json
import os

router = APIRouter(tags=["pages"])

class PageCreate(BaseModel):
    url: str
    title: str
    clean_text: str
    raw_html: str
    markdown_checksum: str
    markdown_changed: Optional[str] = None
    last_seen: Optional[str] = None
    metadata: Optional[dict] = {}
    page_type: Optional[str] = None

class PageResponse(BaseModel):
    id: str
    url: str
    title: str
    clean_text: str
    raw_html: str
    markdown_checksum: str
    markdown_changed: str
    metadata: dict
    last_seen: str
    summary_vec: Optional[List[float]]
    embedded_at: Optional[str]
    page_type: Optional[str]

class SimilarPageResponse(BaseModel):
    id: str
    url: str
    title: str
    similarity: float

class CandidateLinksRequest(BaseModel):
    page_id: str
    summary_vec: List[float]
    limit: int = 5

@router.post("/batch", response_model=dict)
async def upsert_pages_batch(
    pages_data: List[PageCreate],
    db = Depends(get_db)
):
    """Batch upsert pages"""
    try:
        # Convert to format expected by stored procedure
        pages = []
        for page in pages_data:
            pages.append({
                "url": page.url,
                "title": page.title,
                "clean_text": page.clean_text,
                "raw_html": page.raw_html,
                "markdown_checksum": page.markdown_checksum,
                "markdown_changed": page.markdown_changed if hasattr(page, 'markdown_changed') else None,
                "last_seen": page.last_seen if hasattr(page, 'last_seen') else None,
                "metadata": page.metadata,
                "page_type": page.page_type
            })
        
        # Call stored procedure with JSONB data
        import json
        result = await db.execute_stored_procedure("upsert_pages_batch", json.dumps(pages))
        
        return {"message": f"Successfully processed pages", "count": len(pages)}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/", response_model=List[PageResponse])
async def get_all_pages(db = Depends(get_db)):
    """Get all pages from the database"""
    try:
        result = await db.fetch_stored_procedure("get_all_pages")
        
        pages = []
        for row in result:
            # Convert datetime objects to strings
            markdown_changed = row.get('markdown_changed')
            if markdown_changed:
                markdown_changed = markdown_changed.isoformat()
            
            last_seen = row.get('last_seen')
            if last_seen:
                last_seen = last_seen.isoformat()
            
            embedded_at = row.get('embedded_at')
            if embedded_at:
                embedded_at = embedded_at.isoformat()
            
            # Handle metadata JSON
            metadata = row.get('metadata', {})
            if isinstance(metadata, str):
                import json
                try:
                    metadata = json.loads(metadata)
                except:
                    metadata = {}
            
            # Handle summary_vec - convert from string to list if needed
            summary_vec = row.get('summary_vec')
            if isinstance(summary_vec, str):
                import json
                try:
                    summary_vec = json.loads(summary_vec)
                except:
                    summary_vec = None
            
            page = PageResponse(
                id=str(row.get('id')),
                url=row.get('url'),
                title=row.get('title'),
                clean_text=row.get('clean_text'),
                raw_html=row.get('raw_html'),
                markdown_checksum=row.get('markdown_checksum'),
                markdown_changed=markdown_changed or "",
                metadata=metadata,
                last_seen=last_seen or "",
                summary_vec=summary_vec,
                embedded_at=embedded_at,
                page_type=row.get('page_type')
            )
            pages.append(page)
        
        return pages
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/needing-ga", response_model=List[dict])
async def get_pages_needing_ga_enrichment(db = Depends(get_db)):
    """Get pages that need GA/GSC enrichment (ga_captured_at is NULL or > 8 days old)"""
    try:
        query = """
        SELECT p.id, p.url
        FROM pages p
        LEFT JOIN page_metrics pm ON p.id = pm.page_id
        WHERE pm.ga_captured_at IS NULL
           OR pm.ga_captured_at < (NOW() - INTERVAL '8 days')
        """
        
        result = await db.execute_query(query)
        
        pages = []
        for row in result:
            page = {
                "id": str(row.get('id')),
                "url": row.get('url')
            }
            pages.append(page)
        
        return pages
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/classify-types")
async def classify_page_types(db = Depends(get_db)):
    """Classify all pages by their URL type"""
    try:
        # Get all pages
        query = "SELECT id, url FROM pages"
        result = await db.execute_query(query)
        
        # Classification logic (copied from webpage_type_classifier.py)
        def classify_url(url: str) -> str:
            url = url.lower()
            
            patterns = {
                "blog": [r"/blog[s]?/", r"/news/", r"/articles/", r"/insights/"],
                "services": [r"/services?/", r"/solutions/", r"/offerings/"],
                "about": [r"/about[-/]?", r"/company/"],
                "contact": [r"/contact[-/]?", r"/get-in-touch/"],
                "careers": [r"/careers?/", r"/jobs?/"],
                "case_study": [r"/case-studies?/", r"/success-stories?/"],
                "home": [r"/$", r"/index.html$", r"/home/"],
                "product": [r"/product[s]?/", r"/pricing/"]
            }
            
            import re
            for label, regexes in patterns.items():
                for pattern in regexes:
                    if re.search(pattern, url):
                        return label
            
            return "other"
        
        # Classify each page
        updates = []
        for row in result:
            page_id = row.get('id')
            url = row.get('url')
            if page_id and url:
                page_type = classify_url(url)
                updates.append({
                    "id": page_id,
                    "page_type": page_type
                })
        
        # Update pages with their types
        if updates:
            update_query = "UPDATE pages SET page_type = $1 WHERE id = $2"
            for update in updates:
                await db.execute_query(update_query, [update["page_type"], update["id"]])
        
        return {"message": f"Classified {len(updates)} pages"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/needing-dfs", response_model=List[dict])
async def get_pages_needing_dfs(db = Depends(get_db)):
    """Get pages that need DFS crawling (no metrics, content changed, or > 7 days old)"""
    try:
        result = await db.fetch_stored_procedure("get_pages_needing_dfs")
        
        pages = []
        for row in result:
            page = {
                "id": str(row.get('id')),
                "url": row.get('url')
            }
            pages.append(page)
        
        return pages
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/for-keyword-planning", response_model=List[dict])
async def get_pages_for_keyword_planning(db = Depends(get_db)):
    """Get pages that need keyword planning (with impressions filter and no recent plans)"""
    try:
        result = await db.fetch_stored_procedure("get_pages_for_keyword_planning_with_impressions")
        
        pages = []
        for row in result:
            page = {
                "id": str(row.get('id')),
                "url": row.get('url'),
                "page_type": row.get('page_type'),
                "clean_text": row.get('clean_text'),
                "summary_vec": row.get('summary_vec')
            }
            pages.append(page)
        
        return pages
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/for-analysis", response_model=List[dict])
async def get_pages_for_analysis(limit: Optional[int] = None, db = Depends(get_db)):
    """Get pages that need analysis (SEO score < 90 and have checks data)"""
    try:
        # Query the pages_for_analysis view
        query = "SELECT * FROM pages_for_analysis"
        params = []
        if limit is not None:
            query += " LIMIT $1"
            params = [limit]
        result = await db.execute_query(query, params)
        
        pages = []
        for row in result:
            # Convert datetime objects to strings
            last_seen = row.get('last_seen')
            if last_seen:
                last_seen = last_seen.isoformat()
            
            ga_captured_at = row.get('ga_captured_at')
            if ga_captured_at:
                ga_captured_at = ga_captured_at.isoformat()
            
            # Handle checks JSON
            checks = row.get('checks', {})
            if isinstance(checks, str):
                import json
                try:
                    checks = json.loads(checks)
                except:
                    checks = {}
            
            page = {
                "id": str(row.get('id')),
                "url": row.get('url'),
                "title": row.get('title'),
                "clean_text": row.get('clean_text'),
                "raw_html": row.get('raw_html'),
                "markdown_checksum": row.get('markdown_checksum'),
                "page_type": row.get('page_type'),
                "last_seen": last_seen or "",
                "ctr": row.get('ctr'),
                "impressions": row.get('impressions'),
                "bounce_rate": row.get('bounce_rate'),
                "ga_captured_at": ga_captured_at or "",
                "seo_score": row.get('seo_score'),
                "checks": checks,
                "lcp": row.get('lcp', 0.0),
                "cls": row.get('cls', 0.0),
                "fid": row.get('fid', 0.0)
            }
            pages.append(page)
        
        return pages
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/for-embedding", response_model=List[dict])
async def get_pages_for_embedding(db = Depends(get_db)):
    """Get pages that need embedding"""
    try:
        print(f"[DEBUG] Calling get_pages_for_embedding stored procedure")
        result = await db.fetch_stored_procedure("get_pages_for_embedding")
        print(f"[DEBUG] Stored procedure returned {len(result) if result else 0} rows")
        
        pages = []
        for row in result:
            page = {
                "id": str(row.get('id')),
                "url": row.get('url'),
                "clean_text": row.get('clean_text'),
                "page_type": row.get('page_type')
            }
            pages.append(page)
        
        print(f"[DEBUG] Returning {len(pages)} pages for embedding")
        return pages
    except Exception as e:
        print(f"[DEBUG] Exception in get_pages_for_embedding: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/debug-embedding", response_model=List[dict])
async def debug_embedding_logic(db = Depends(get_db)):
    """Debug endpoint to see what data we have"""
    try:
        # Get some sample data to see what we're working with
        query = """
        SELECT id, url, 
               markdown_changed, 
               last_seen, 
               embedded_at, 
               summary_vec IS NULL as no_summary_vec,
               ABS(EXTRACT(EPOCH FROM (markdown_changed - last_seen))) as time_diff_seconds,
               (summary_vec IS NULL OR embedded_at IS NULL) as condition1,
               (markdown_changed IS NOT NULL AND last_seen IS NOT NULL AND ABS(EXTRACT(EPOCH FROM (markdown_changed - last_seen))) <= 60) as condition2
        FROM pages 
        LIMIT 5
        """
        result = await db.execute_query(query)
        
        debug_data = []
        for row in result:
            debug_data.append({
                "id": str(row.get('id')),
                "url": row.get('url'),
                "markdown_changed": str(row.get('markdown_changed')) if row.get('markdown_changed') else None,
                "last_seen": str(row.get('last_seen')) if row.get('last_seen') else None,
                "embedded_at": str(row.get('embedded_at')) if row.get('embedded_at') else None,
                "no_summary_vec": row.get('no_summary_vec'),
                "time_diff_seconds": row.get('time_diff_seconds'),
                "condition1": row.get('condition1'),
                "condition2": row.get('condition2')
            })
        
        return debug_data
    except Exception as e:
        print(f"[DEBUG] Exception in debug_embedding_logic: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/test-embedding-logic", response_model=List[dict])
async def test_embedding_logic(db = Depends(get_db)):
    """Test the exact same logic as the stored procedure"""
    try:
        # Test the exact same logic as the stored procedure
        query = """
        SELECT p.id, p.url, p.clean_text, p.page_type
        FROM pages p
        WHERE 
            -- Never embedded before
            (p.summary_vec IS NULL OR p.embedded_at IS NULL)
            OR
            -- Content changed and needs re-embedding: last_seen = markdown_changed within 1 minute margin
            (p.markdown_changed IS NOT NULL 
             AND p.last_seen IS NOT NULL 
             AND ABS(EXTRACT(EPOCH FROM (p.markdown_changed - p.last_seen))) <= 60)
        ORDER BY p.last_seen DESC
        LIMIT 10
        """
        result = await db.execute_query(query)
        
        test_data = []
        for row in result:
            test_data.append({
                "id": str(row.get('id')),
                "url": row.get('url'),
                "clean_text": row.get('clean_text'),
                "page_type": row.get('page_type')
            })
        
        print(f"[DEBUG] Direct query returned {len(test_data)} rows")
        return test_data
    except Exception as e:
        print(f"[DEBUG] Exception in test_embedding_logic: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/test-stored-procedure", response_model=List[dict])
async def test_stored_procedure(db = Depends(get_db)):
    """Test the stored procedure specifically"""
    try:
        print(f"[DEBUG] Testing stored procedure directly")
        result = await db.fetch_stored_procedure("get_pages_for_embedding")
        print(f"[DEBUG] Stored procedure returned {len(result) if result else 0} rows")
        
        test_data = []
        for row in result:
            test_data.append({
                "id": str(row.get('id')),
                "url": row.get('url'),
                "clean_text": row.get('clean_text'),
                "page_type": row.get('page_type')
            })
        
        return test_data
    except Exception as e:
        print(f"[DEBUG] Exception in test_stored_procedure: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/debug-corrected-logic", response_model=List[dict])
async def debug_corrected_logic(db = Depends(get_db)):
    """Debug the corrected logic to see what data we have"""
    try:
        # Get some sample data to see what we're working with
        query = """
        SELECT id, url, 
               markdown_changed, 
               embedded_at, 
               embedded_at IS NULL as condition1,
               (markdown_changed IS NOT NULL AND embedded_at IS NOT NULL AND embedded_at < markdown_changed) as condition2
        FROM pages 
        LIMIT 5
        """
        result = await db.execute_query(query)
        
        debug_data = []
        for row in result:
            debug_data.append({
                "id": str(row.get('id')),
                "url": row.get('url'),
                "markdown_changed": str(row.get('markdown_changed')) if row.get('markdown_changed') else None,
                "embedded_at": str(row.get('embedded_at')) if row.get('embedded_at') else None,
                "condition1": row.get('condition1'),
                "condition2": row.get('condition2')
            })
        
        return debug_data
    except Exception as e:
        print(f"[DEBUG] Exception in debug_corrected_logic: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/similar", response_model=List[SimilarPageResponse])
async def get_similar_pages(
    query_vector: List[float],
    limit: int = 10,
    exclude_page_id: Optional[str] = None,
    db = Depends(get_db)
):
    """Get similar pages using vector similarity search"""
    try:
        # Convert list to vector format
        vector_str = f"[{','.join(map(str, query_vector))}]"
        
        result = await db.fetch_stored_procedure("get_similar_pages", vector_str, limit, exclude_page_id)
        
        pages = []
        for row in result:
            page = SimilarPageResponse(
                id=str(row.get('id')),
                url=row.get('url'),
                title=row.get('title'),
                similarity=row.get('similarity')
            )
            pages.append(page)
        
        return pages
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/candidate-links", response_model=List[dict])
async def get_candidate_links(
    request: CandidateLinksRequest,
    db = Depends(get_db)
):
    """Get candidate links for internal linking using vector similarity"""
    try:
        vector_str = f"[{','.join(map(str, request.summary_vec))}]"
        result = await db.fetch_stored_procedure("get_candidate_links", request.page_id, vector_str, request.limit)
        
        candidates = []
        for row in result:
            candidate = {
                "url": row.get('url'),
                "title": row.get('title'),
                "similarity": row.get('similarity')
            }
            candidates.append(candidate)
        
        return candidates
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/{page_id}", response_model=Optional[PageResponse])
async def get_page(page_id: str, db = Depends(get_db)):
    """Get page by page_id"""
    try:
        # Since there's no get_page function, we'll use a direct query
        query = f"SELECT * FROM pages WHERE id = '{page_id}'"
        result = await db.execute_query(query)
        
        if not result or not result[0]:
            return None
        
        row = result[0]
        page = PageResponse(
            id=str(row.get('id')),
            url=row.get('url'),
            title=row.get('title'),
            clean_text=row.get('clean_text'),
            raw_html=row.get('raw_html'),
            markdown_checksum=row.get('markdown_checksum'),
            markdown_changed=row.get('markdown_changed'),
            metadata=row.get('metadata', {}),
            last_seen=row.get('last_seen'),
            summary_vec=row.get('summary_vec'),
            embedded_at=row.get('embedded_at'),
            latest_snapshot=str(row.get('latest_snapshot')) if row.get('latest_snapshot') else None,
            page_type=row.get('page_type')
        )
        
        return page
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/url/{url:path}", response_model=Optional[PageResponse])
async def get_page_by_url(url: str, db = Depends(get_db)):
    """Get page by URL"""
    try:
        result = await db.fetch_stored_procedure("get_page_by_url", url)
        
        if not result or not result[0]:
            return None
        
        row = result[0]
        
        # Convert datetime objects to strings
        markdown_changed = row.get('markdown_changed')
        if markdown_changed:
            markdown_changed = markdown_changed.isoformat()
        
        last_seen = row.get('last_seen')
        if last_seen:
            last_seen = last_seen.isoformat()
        
        embedded_at = row.get('embedded_at')
        if embedded_at:
            embedded_at = embedded_at.isoformat()
        
        # Handle metadata JSON
        metadata = row.get('metadata', {})
        if isinstance(metadata, str):
            import json
            try:
                metadata = json.loads(metadata)
            except:
                metadata = {}
        
        # Handle summary_vec - convert from string to list if needed
        summary_vec = row.get('summary_vec')
        if isinstance(summary_vec, str):
            import json
            try:
                summary_vec = json.loads(summary_vec)
            except:
                summary_vec = None
        
        page = PageResponse(
            id=str(row.get('id')),
            url=row.get('url'),
            title=row.get('title'),
            clean_text=row.get('clean_text'),
            raw_html=row.get('raw_html'),
            markdown_checksum=row.get('markdown_checksum'),
            markdown_changed=markdown_changed or "",
            metadata=metadata,
            last_seen=last_seen or "",
            summary_vec=summary_vec,
            embedded_at=embedded_at,
            page_type=row.get('page_type')
        )
        
        return page
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.put("/{page_id}/embedding")
async def update_page_embedding(
    page_id: str,
    embedding: List[float],
    db = Depends(get_db)
):
    """Update page embedding"""
    try:
        vector_str = f"[{','.join(map(str, embedding))}]"
        
        result = await db.execute_stored_procedure("update_page_embedding", page_id, vector_str)
        
        return {"message": "Embedding updated successfully", "success": True}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/{page_id}")
async def delete_page(page_id: str, db = Depends(get_db)):
    """Delete page by page_id"""
    try:
        await db.execute_query(f"DELETE FROM pages WHERE id = '{page_id}'")
        return {"message": f"Deleted page {page_id}"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e)) 