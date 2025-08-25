-- Database Schema for Webscraper RAG System
-- This file creates all tables needed for the application

-- Enable pgvector extension
CREATE EXTENSION IF NOT EXISTS vector;

-- Pages table - stores scraped web pages
CREATE TABLE IF NOT EXISTS pages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    url TEXT UNIQUE NOT NULL,
    title TEXT NOT NULL,
    clean_text TEXT NOT NULL,
    raw_html TEXT NOT NULL,
    markdown_checksum TEXT NOT NULL,
    markdown_changed TIMESTAMP WITH TIME ZONE NOT NULL,
    metadata JSONB NOT NULL DEFAULT '{}',
    last_seen TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    summary_vec vector(1024), -- BGE embedding dimension
    embedded_at TIMESTAMP WITH TIME ZONE,
    page_type TEXT
);

-- Chunks table - stores text chunks with embeddings
CREATE TABLE IF NOT EXISTS chunks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    page_id UUID NOT NULL REFERENCES pages(id) ON DELETE CASCADE,
    chunk_index INTEGER NOT NULL,
    text TEXT,
    vec vector(1024), -- BGE embedding dimension
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(page_id, chunk_index)
);

-- Keywords table - stores extracted keywords
CREATE TABLE IF NOT EXISTS keywords (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    page_id UUID NOT NULL REFERENCES pages(id) ON DELETE CASCADE,
    phrase TEXT NOT NULL,
    embedding vector(1024),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Page metrics table - stores SEO and analytics data
CREATE TABLE IF NOT EXISTS page_metrics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    page_id UUID NOT NULL REFERENCES pages(id) ON DELETE CASCADE,
    seo_score FLOAT,
    checks JSONB DEFAULT '{}',
    lcp FLOAT, -- Largest Contentful Paint
    cls FLOAT, -- Content Length Competition
    fid FLOAT,  -- Feature Importance
    page_type TEXT,
    ctr FLOAT, -- Click Through Rate
    impressions INTEGER,
    bounce_rate FLOAT,
    dfs_captured_at TIMESTAMP WITH TIME ZONE,
    ga_captured_at TIMESTAMP WITH TIME ZONE,
    domain TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Page local keywords table - stores local SEO keywords for pages
CREATE TABLE IF NOT EXISTS page_local_keywords (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    page_id UUID NOT NULL REFERENCES pages(id) ON DELETE CASCADE,
    keyword TEXT NOT NULL,
    intent TEXT,
    local_modifier TEXT,
    competition TEXT,
    search_volume INTEGER,
    raw_response JSONB DEFAULT '{}',
    kw_vector vector(1024), -- BGE-Large-EN dimension (same as pages.summary_vec)
    generated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(page_id, keyword)
);

-- Page local plans table - stores content plans for pages
CREATE TABLE IF NOT EXISTS page_local_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    page_id UUID NOT NULL REFERENCES pages(id) ON DELETE CASCADE,
    plan_json JSONB NOT NULL DEFAULT '{}',
    generated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(page_id)
);

-- Domain text targets table - stores content guidelines per domain
CREATE TABLE IF NOT EXISTS domain_text_targets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    domain TEXT UNIQUE NOT NULL,
    easy_floor FLOAT NOT NULL,
    smooth_floor FLOAT NOT NULL,
    needs_simplication_floor FLOAT NOT NULL,
    sentiment_min FLOAT NOT NULL,
    sentiment_max FLOAT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Gap outlines table - stores content gap analysis
CREATE TABLE IF NOT EXISTS gap_outlines (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    page_id UUID NOT NULL REFERENCES pages(id) ON DELETE CASCADE,
    keyword TEXT NOT NULL,
    intent TEXT NOT NULL,
    local_modifier TEXT NOT NULL,
    competition TEXT NOT NULL,
    search_volume INTEGER NOT NULL,
    raw_response JSONB NOT NULL DEFAULT '{}',
    generated_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- SEO A/B tests table
CREATE TABLE IF NOT EXISTS seo_ab_tests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    page_id UUID NOT NULL REFERENCES pages(id) ON DELETE CASCADE,
    issue TEXT NOT NULL,
    test_group TEXT NOT NULL,
    page_type TEXT NOT NULL,
    recommendation TEXT NOT NULL,
    track TEXT NOT NULL CHECK (track IN ('A', 'B', 'C')),
    is_singleton BOOLEAN NOT NULL DEFAULT false,
    fix_applied BOOLEAN NOT NULL DEFAULT false,
    applied_at TIMESTAMP WITH TIME ZONE,
    result_measured_at TIMESTAMP WITH TIME ZONE,
    notes TEXT,
    before_metrics_id UUID REFERENCES page_metrics(id),
    after_metrics_id UUID REFERENCES page_metrics(id),
    impacts_json JSONB NOT NULL DEFAULT '{}',
    urgency INTEGER NOT NULL,
    time_to_fix INTEGER NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- SEO recommendations table
CREATE TABLE IF NOT EXISTS seo_recommendations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    page_id UUID NOT NULL REFERENCES pages(id) ON DELETE CASCADE,
    issues JSONB NOT NULL DEFAULT '{}',
    recommendations JSONB NOT NULL DEFAULT '{}',
    analyzed_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Webpage tone metrics table
CREATE TABLE IF NOT EXISTS webpage_tone_metrics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    page_id UUID NOT NULL REFERENCES pages(id) ON DELETE CASCADE,
    analyzed_at TIMESTAMP WITH TIME ZONE NOT NULL,
    sentiment_compound FLOAT NOT NULL,
    sentiment_positive FLOAT NOT NULL,
    sentiment_negative FLOAT NOT NULL,
    sentiment_neutral FLOAT NOT NULL,
    tone_vector vector(768), -- Tone embedding dimension
    smog_readability_index FLOAT NOT NULL,
    automated_readability_index FLOAT NOT NULL,
    dale_chall_readability_index FLOAT NOT NULL,
    flesch_kincaid_readability_index FLOAT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_pages_url ON pages(url);
CREATE INDEX IF NOT EXISTS idx_pages_last_seen ON pages(last_seen DESC);
CREATE INDEX IF NOT EXISTS idx_pages_summary_vec ON pages USING ivfflat (summary_vec vector_cosine_ops) WITH (lists = 100);

CREATE INDEX IF NOT EXISTS idx_chunks_page_id ON chunks(page_id);
CREATE INDEX IF NOT EXISTS idx_chunks_vec ON chunks USING ivfflat (vec vector_cosine_ops) WITH (lists = 100);

CREATE INDEX IF NOT EXISTS idx_keywords_page_id ON keywords(page_id);
CREATE INDEX IF NOT EXISTS idx_keywords_embedding ON keywords USING ivfflat (embedding vector_cosine_ops) WITH (lists = 100);

CREATE INDEX IF NOT EXISTS idx_page_metrics_page_id ON page_metrics(page_id);
CREATE INDEX IF NOT EXISTS idx_page_metrics_domain ON page_metrics(domain);

CREATE INDEX IF NOT EXISTS idx_page_local_keywords_page_id ON page_local_keywords(page_id);
CREATE INDEX IF NOT EXISTS idx_page_local_keywords_embedding ON page_local_keywords USING ivfflat (kw_vector vector_cosine_ops) WITH (lists = 100);

CREATE INDEX IF NOT EXISTS idx_page_local_plans_page_id ON page_local_plans(page_id);

CREATE INDEX IF NOT EXISTS idx_gap_outlines_page_id ON gap_outlines(page_id);
CREATE INDEX IF NOT EXISTS idx_gap_outlines_keyword ON gap_outlines(keyword);

CREATE INDEX IF NOT EXISTS idx_seo_ab_tests_page_id ON seo_ab_tests(page_id);
CREATE INDEX IF NOT EXISTS idx_seo_ab_tests_track ON seo_ab_tests(track);

CREATE INDEX IF NOT EXISTS idx_seo_recommendations_page_id ON seo_recommendations(page_id);

CREATE INDEX IF NOT EXISTS idx_webpage_tone_metrics_page_id ON webpage_tone_metrics(page_id);
CREATE INDEX IF NOT EXISTS idx_webpage_tone_metrics_tone_vector ON webpage_tone_metrics USING ivfflat (tone_vector vector_cosine_ops) WITH (lists = 100); 