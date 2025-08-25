from fastapi import FastAPI, Depends
from fastapi.middleware.cors import CORSMiddleware
import os
from dotenv import load_dotenv

from .database import db
from .routers import pages, vectors, chunks, keywords, page_metrics, domain_text_targets, gap_outlines, seo_ab_tests, seo_recommendations, tone_metrics, page_local_keywords, page_local_plans, frontend

load_dotenv()

app = FastAPI(
    title="Database API",
    description="API service for database operations with stored procedures and pgvector support",
    version="1.0.0"
)

# CORS middleware - allow all origins for development
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Allow all origins for development
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Health check
@app.get("/health")
async def health_check():
    return {
        "success": True,
        "message": "Database API is running",
        "timestamp": "2024-01-01T00:00:00Z"
    }

# Include routers
app.include_router(pages.router, prefix="/api/pages", tags=["pages"])
app.include_router(vectors.router, prefix="/api/vectors", tags=["vectors"])
app.include_router(chunks.router, prefix="/api/chunks", tags=["chunks"])
app.include_router(keywords.router, prefix="/api/keywords", tags=["keywords"])
app.include_router(page_metrics.router, prefix="/api/page-metrics", tags=["page-metrics"])
app.include_router(domain_text_targets.router, prefix="/api/domain-text-targets", tags=["domain-text-targets"])
app.include_router(gap_outlines.router, prefix="/api/gap-outlines", tags=["gap-outlines"])
app.include_router(seo_ab_tests.router, prefix="/api/seo-ab-tests", tags=["seo-ab-tests"])
app.include_router(seo_recommendations.router, prefix="/api/seo-recommendations", tags=["seo-recommendations"])
app.include_router(tone_metrics.router, prefix="/api/tone-metrics", tags=["tone-metrics"])
app.include_router(page_local_keywords.router, prefix="/api/page-local-keywords", tags=["page-local-keywords"])
app.include_router(page_local_plans.router, prefix="/api/page-local-plans", tags=["page-local-plans"])
app.include_router(frontend.router, prefix="/api/frontend", tags=["frontend"])

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=3001) 