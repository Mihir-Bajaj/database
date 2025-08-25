from pydantic import BaseModel, Field
from typing import Optional, List, Any, Dict
from datetime import datetime
from enum import Enum

class ABTestTrack(str, Enum):
    A = "A"
    B = "B"
    C = "C"

class PageBase(BaseModel):
    url: str
    title: str
    clean_text: str
    raw_html: str
    markdown_checksum: str
    markdown_changed: datetime
    metadata: Dict[str, Any]
    last_seen: datetime
    summary_vec: Optional[List[float]] = None
    embedded_at: Optional[datetime] = None

class PageCreate(PageBase):
    pass

class PageUpdate(BaseModel):
    url: Optional[str] = None
    title: Optional[str] = None
    clean_text: Optional[str] = None
    raw_html: Optional[str] = None
    markdown_checksum: Optional[str] = None
    markdown_changed: Optional[datetime] = None
    metadata: Optional[Dict[str, Any]] = None
    last_seen: Optional[datetime] = None
    summary_vec: Optional[List[float]] = None
    embedded_at: Optional[datetime] = None

class Page(PageBase):
    id: str
    
    class Config:
        from_attributes = True

class ChunkBase(BaseModel):
    page_id: str
    chunk_index: int
    text: Optional[str] = None
    vec: Optional[List[float]] = None

class ChunkCreate(ChunkBase):
    pass

class Chunk(ChunkBase):
    id: str
    
    class Config:
        from_attributes = True

class KeywordBase(BaseModel):
    page_id: str
    phrase: str
    embedding: Optional[List[float]] = None

class KeywordCreate(KeywordBase):
    pass

class Keyword(KeywordBase):
    id: str
    
    class Config:
        from_attributes = True

class PageMetricsBase(BaseModel):
    page_id: str
    seo_score: float
    checks: Dict[str, Any]
    location: str
    lcp: float
    clc: float
    fi: float
    page_type: str
    ctr: float
    impressions: int
    bounce_rate: float
    dfs_captured_at: datetime
    ga_captured_at: datetime
    domain: str

class PageMetricsCreate(PageMetricsBase):
    pass

class PageMetrics(PageMetricsBase):
    id: str
    
    class Config:
        from_attributes = True

class DomainTextTargetsBase(BaseModel):
    domain: str
    easy_floor: float
    smooth_floor: float
    needs_simplication_floor: float
    sentiment_min: float
    sentiment_max: float

class DomainTextTargetsCreate(DomainTextTargetsBase):
    pass

class DomainTextTargets(DomainTextTargetsBase):
    id: str
    
    class Config:
        from_attributes = True

class GapOutlinesBase(BaseModel):
    page_id: str
    keyword: str
    intent: str
    local_modifier: str
    competition: str
    search_volume: int
    raw_response: Dict[str, Any]
    generated_at: datetime

class GapOutlinesCreate(GapOutlinesBase):
    pass

class GapOutlines(GapOutlinesBase):
    id: str
    
    class Config:
        from_attributes = True

class SEOABTestsBase(BaseModel):
    page_id: str
    issue: str
    test_group: str
    page_type: str
    recommendation: str
    track: ABTestTrack
    is_singleton: bool
    fix_applied: bool
    applied_at: Optional[datetime] = None
    result_measured_at: Optional[datetime] = None
    notes: str
    before_metrics_id: str
    after_metrics_id: str
    impacts_json: Dict[str, Any]
    urgency: int
    time_to_fix: int

class SEOABTestsCreate(SEOABTestsBase):
    pass

class SEOABTests(SEOABTestsBase):
    id: str
    
    class Config:
        from_attributes = True

class SEORecommendationsBase(BaseModel):
    page_id: str
    issues: Dict[str, Any]
    recommendations: Dict[str, Any]
    analyzed_at: datetime

class SEORecommendationsCreate(SEORecommendationsBase):
    pass

class SEORecommendations(SEORecommendationsBase):
    id: str
    
    class Config:
        from_attributes = True

class WebpageToneMetricsBase(BaseModel):
    page_id: str
    analyzed_at: datetime
    sentiment_compound: float
    sentiment_positive: float
    sentiment_negative: float
    sentiment_neutral: float
    tone_vector: List[float]
    smog_readability_index: float
    automated_readability_index: float
    dale_chall_readability_index: float
    flesch_kincaid_readability_index: float

class WebpageToneMetricsCreate(WebpageToneMetricsBase):
    pass

class WebpageToneMetrics(WebpageToneMetricsBase):
    id: str
    
    class Config:
        from_attributes = True

class PageLocalKeywordBase(BaseModel):
    page_id: str
    keyword: str
    intent: Optional[str] = None
    local_modifier: Optional[str] = None
    competition: Optional[str] = None
    search_volume: Optional[int] = None
    raw_response: Optional[Dict[str, Any]] = {}
    kw_vector: Optional[List[float]] = None
    generated_at: datetime

class PageLocalKeywordCreate(PageLocalKeywordBase):
    pass

class PageLocalKeyword(PageLocalKeywordBase):
    id: str
    
    class Config:
        from_attributes = True

class PageLocalPlanBase(BaseModel):
    page_id: str
    plan_json: Dict[str, Any]
    generated_at: datetime
    created_at: datetime

class PageLocalPlanCreate(PageLocalPlanBase):
    pass

class PageLocalPlan(PageLocalPlanBase):
    id: str
    
    class Config:
        from_attributes = True

# API Response Models
class PaginatedResponse(BaseModel):
    data: List[Any]
    pagination: Dict[str, Any]

class EmbeddingRequest(BaseModel):
    url: str
    page_vector: List[float]
    chunks: List[Dict[str, Any]]

class SearchRequest(BaseModel):
    vector: List[float]
    limit: int = 10

class APIResponse(BaseModel):
    success: bool
    data: Optional[Any] = None
    error: Optional[str] = None
    message: Optional[str] = None 