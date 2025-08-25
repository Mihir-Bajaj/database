from typing import List, Optional, Dict, Any
from pydantic import BaseModel
from fastapi import APIRouter, Depends, HTTPException
import json
from ..database import get_db, Database
from ..models import APIResponse

router = APIRouter(tags=["seo-ab-tests"])

@router.post("/batch", response_model=APIResponse)
async def upsert_seo_ab_tests_batch(
    tests_data: List[Dict[str, Any]],
    db: Database = Depends(get_db)
):
    """Upsert SEO A/B tests in batch"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            result = await conn.fetchval(
                "SELECT upsert_seo_ab_tests_batch($1)",
                json.dumps(tests_data)
            )
        
        return APIResponse(
            success=True,
            message=f"Successfully processed {result} SEO A/B tests",
            data={"processed_count": result}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error upserting SEO A/B tests: {str(e)}")

@router.post("/single", response_model=APIResponse)
async def upsert_seo_ab_test(
    page_url: str,
    issue: str,
    test_group: str,
    page_type: str,
    recommendation: str,
    track: str,
    is_singleton: bool = False,
    urgency: int = 2,
    time_to_fix: int = 7,
    impacts_json: Dict[str, Any] = None,
    db: Database = Depends(get_db)
):
    """Upsert a single SEO A/B test"""
    try:
        if impacts_json is None:
            impacts_json = {}
        
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            test_id = await conn.fetchval(
                "SELECT upsert_seo_ab_test($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)",
                page_url, issue, test_group, page_type, recommendation, track, is_singleton, urgency, time_to_fix, json.dumps(impacts_json)
            )
        
        return APIResponse(
            success=True,
            message="SEO A/B test upserted successfully",
            data={"test_id": str(test_id)}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error upserting SEO A/B test: {str(e)}")

@router.get("/pending-before", response_model=List[dict])
async def get_pending_before_tests(db = Depends(get_db)):
    """Get A/B tests that need before metrics"""
    try:
        query = """
        SELECT * FROM seo_ab_tests 
        WHERE before_metrics_id IS NULL
        """
        
        result = await db.execute_query(query)
        
        tests = []
        for row in result:
            test = {
                "id": str(row.get('id')),
                "url": row.get('url'),
                "issue": row.get('issue'),
                "test_group": row.get('test_group'),
                "track": row.get('track'),
                "before_metrics_id": str(row.get('before_metrics_id')) if row.get('before_metrics_id') else None,
                "after_metrics_id": str(row.get('after_metrics_id')) if row.get('after_metrics_id') else None,
                "fix_applied": row.get('fix_applied'),
                "applied_at": row.get('applied_at').isoformat() if row.get('applied_at') else None,
                "created_at": row.get('created_at').isoformat() if row.get('created_at') else None
            }
            tests.append(test)
        
        return tests
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/pending-after")
async def get_pending_after_tests(db = Depends(get_db)):
    """Get A/B tests that need after metrics"""
    try:
        # First, let's see what's in seo_ab_tests without the JOIN
        debug_query = """
        SELECT sat.id, sat.page_id, sat.fix_applied, sat.after_metrics_id, sat.applied_at, sat.track
        FROM seo_ab_tests sat
        WHERE sat.fix_applied = TRUE
          AND sat.after_metrics_id IS NULL
        """
        
        debug_result = await db.execute_query(debug_query)
        print("🔍 DEBUG: Raw seo_ab_tests data:")
        for row in debug_result:
            print(f"   Test ID: {row.get('id')}")
            print(f"   Page ID: {row.get('page_id')}")
            print(f"   Track: {row.get('track')}")
            print(f"   Applied At: {row.get('applied_at')}")
            print(f"   ---")
        
        # Now let's check if these page_ids exist in pages table
        for row in debug_result:
            page_id = row.get('page_id')
            if page_id:
                page_check_query = f"SELECT id, url FROM pages WHERE id = '{page_id}'"
                page_check_result = await db.execute_query(page_check_query)
                if page_check_result:
                    print(f"✅ Page {page_id} exists in pages table: {page_check_result[0].get('url')}")
                else:
                    print(f"❌ Page {page_id} NOT found in pages table")
        
        # Now run the actual query
        query = """
        SELECT sat.*, p.url, p.id as page_id
        FROM seo_ab_tests sat
        JOIN pages p ON sat.page_id = p.id
        WHERE sat.fix_applied = TRUE
          AND sat.after_metrics_id IS NULL
          AND now() >= sat.applied_at + (
                CASE sat.track WHEN 'A' THEN interval '7 day'
                              WHEN 'B' THEN interval '28 day'
                              ELSE         interval '56 day' END )
        """
        
        result = await db.execute_query(query)
        print(f"🔍 DEBUG: JOIN query returned {len(result)} rows")
        
        # Add debug info to response
        debug_info = {
            "debug_message": "Check database API logs for detailed debug output",
            "join_results_count": len(result),
            "raw_seo_ab_tests_count": len(debug_result)
        }
        
        tests = []
        for row in result:
            test = {
                "id": str(row.get('id')),
                "page_id": str(row.get('page_id')),
                "url": row.get('url'),
                "issue": row.get('issue'),
                "test_group": row.get('test_group'),
                "track": row.get('track'),
                "before_metrics_id": str(row.get('before_metrics_id')) if row.get('before_metrics_id') else None,
                "after_metrics_id": str(row.get('after_metrics_id')) if row.get('after_metrics_id') else None,
                "fix_applied": row.get('fix_applied'),
                "applied_at": row.get('applied_at').isoformat() if row.get('applied_at') else None,
                "created_at": row.get('created_at').isoformat() if row.get('created_at') else None
            }
            tests.append(test)
        
        # Return debug info along with tests
        return {
            "debug": debug_info,
            "tests": tests
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/", response_model=List[dict])
async def get_all_ab_tests(db = Depends(get_db)):
    """Get all A/B tests for generating PDF reports"""
    try:
        query = """
        SELECT sat.*, p.url
        FROM seo_ab_tests sat
        JOIN pages p ON sat.page_id = p.id
        ORDER BY sat.track, sat.page_type, sat.issue
        """
        
        result = await db.execute_query(query)
        
        tests = []
        for row in result:
            test = {
                "id": str(row.get('id')),
                "url": row.get('url'),
                "issue": row.get('issue'),
                "test_group": row.get('test_group'),
                "page_type": row.get('page_type'),
                "recommendation": row.get('recommendation'),
                "track": row.get('track'),
                "is_singleton": row.get('is_singleton'),
                "fix_applied": row.get('fix_applied'),
                "applied_at": row.get('applied_at').isoformat() if row.get('applied_at') else None,
                "result_measured_at": row.get('result_measured_at').isoformat() if row.get('result_measured_at') else None,
                "notes": row.get('notes'),
                "before_metrics_id": str(row.get('before_metrics_id')) if row.get('before_metrics_id') else None,
                "after_metrics_id": str(row.get('after_metrics_id')) if row.get('after_metrics_id') else None,
                "impacts_json": row.get('impacts_json', {}),
                "urgency": row.get('urgency'),
                "time_to_fix": row.get('time_to_fix'),
                "created_at": row.get('created_at').isoformat() if row.get('created_at') else None
            }
            tests.append(test)
        
        return tests
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/recommendations-with-baseline", response_model=List[dict])
async def get_recommendations_with_baseline(db = Depends(get_db)):
    """Get recommendations with baseline metrics for A/B test planning"""
    try:
        result = await db.fetch_stored_procedure("get_recommendations_with_baseline")
        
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
                "baseline_id": str(row.get('baseline_id')) if row.get('baseline_id') else None
            }
            recommendations.append(recommendation)
        
        return recommendations
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))



@router.get("/pending-before/list", response_model=List[dict])
async def get_pending_before_tests_list(db = Depends(get_db)):
    """Get pending before tests"""
    try:
        result = await db.fetch_stored_procedure("get_pending_before_tests")
        
        tests = []
        for row in result:
            test = {
                "id": str(row.get('id')),
                "url": row.get('url'),
                "issue": row.get('issue'),
                "test_group": row.get('test_group'),
                "track": row.get('track'),
                "before_metrics_id": str(row.get('before_metrics_id')) if row.get('before_metrics_id') else None,
                "after_metrics_id": str(row.get('after_metrics_id')) if row.get('after_metrics_id') else None,
                "fix_applied": row.get('fix_applied'),
                "applied_at": row.get('applied_at').isoformat() if row.get('applied_at') else None,
                "created_at": row.get('created_at').isoformat() if row.get('created_at') else None
            }
            tests.append(test)
        
        return tests
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/test-endpoint", response_model=dict)
async def test_endpoint():
    """Test endpoint to verify routing"""
    return {"message": "Test endpoint working"}

@router.get("/fix-applied-pages", response_model=List[dict])
async def get_pages_with_fix_applied(db = Depends(get_db)):
    """Get pages that have A/B tests with fix_applied=TRUE and meet time criteria"""
    try:
        result = await db.fetch_stored_procedure("get_pages_with_fix_applied")
        
        pages = []
        for row in result:
            page = {
                "page_id": str(row.get('page_id')),
                "url": row.get('url'),
                "title": row.get('title'),
                "page_type": row.get('page_type'),
                "test_count": row.get('test_count')
            }
            pages.append(page)
        
        return pages
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# Temporarily commented out to debug routing issue
# @router.get("/{test_id}", response_model=Optional[dict])
# async def get_seo_ab_test(test_id: str, db = Depends(get_db)):
#     """Get a single SEO A/B test by ID"""
#     try:
#         result = await db.fetch_stored_procedure("get_seo_ab_test", test_id)
#         
#         if result and len(result) > 0:
#             row = result[0]
#             test = {
#                 "id": str(row.get('id')),
#                 "url": row.get('url'),
#                 "issue": row.get('issue'),
#                 "test_group": row.get('test_group'),
#                 "track": row.get('track'),
#                 "before_metrics_id": str(row.get('before_metrics_id')) if row.get('before_metrics_id') else None,
#                 "after_metrics_id": str(row.get('after_metrics_id')) if row.get('after_metrics_id') else None,
#                 "fix_applied": row.get('fix_applied'),
#                 "applied_at": row.get('applied_at').isoformat() if row.get('applied_at') else None,
#                 "created_at": row.get('created_at').isoformat() if row.get('created_at') else None
#             }
#             return test
#         else:
#             raise HTTPException(status_code=404, detail=f"SEO A/B test with ID {test_id} not found")
#     except Exception as e:
#         raise HTTPException(status_code=500, detail=f"Error fetching SEO A/B test: {str(e)}")

@router.post("/update-metrics", response_model=APIResponse)
async def update_test_metrics(
    test_id: str,
    metrics_id: str,
    phase: str,
    db: Database = Depends(get_db)
):
    """Update test metrics for before/after phase"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            updated = await conn.fetchval(
                "SELECT update_test_metrics($1, $2, $3)",
                test_id, metrics_id, phase
            )
        
        return APIResponse(
            success=True,
            message=f"Test metrics {'updated' if updated else 'not found'}",
            data={"updated": updated}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error updating test metrics: {str(e)}")

@router.post("/update-metrics-batch", response_model=APIResponse)
async def update_ab_test_metrics_batch(
    updates_data: List[Dict[str, Any]],
    db: Database = Depends(get_db)
):
    """Update test metrics in batch"""
    try:
        pool = await db.get_pool()
        async with pool.acquire() as conn:
            result = await conn.fetchval(
                "SELECT update_ab_test_metrics_batch($1)",
                json.dumps(updates_data)
            )
        
        return APIResponse(
            success=True,
            message=f"Successfully updated {result} test metrics",
            data={"processed_count": result}
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error updating test metrics batch: {str(e)}")

@router.get("/check/{test_id}")
async def check_seo_ab_test(test_id: str, db = Depends(get_db)):
    """Check a specific SEO A/B test by ID"""
    try:
        result = await db.execute_query(f"""
            SELECT 
                id, page_id, issue, test_group, track, 
                before_metrics_id, after_metrics_id, fix_applied, applied_at
            FROM seo_ab_tests 
            WHERE id = '{test_id}'
        """)
        
        if result and len(result) > 0:
            test = result[0]
            return {
                "id": str(test.get('id')),
                "page_id": str(test.get('page_id')),
                "issue": test.get('issue'),
                "test_group": test.get('test_group'),
                "track": test.get('track'),
                "before_metrics_id": str(test.get('before_metrics_id')) if test.get('before_metrics_id') else None,
                "after_metrics_id": str(test.get('after_metrics_id')) if test.get('after_metrics_id') else None,
                "fix_applied": test.get('fix_applied'),
                "applied_at": test.get('applied_at').isoformat() if test.get('applied_at') else None
            }
        else:
            return {"error": f"Test {test_id} not found"}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e)) 