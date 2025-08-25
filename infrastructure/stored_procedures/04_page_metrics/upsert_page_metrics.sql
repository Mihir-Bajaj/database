CREATE OR REPLACE FUNCTION upsert_page_metrics(
    page_url TEXT,
    seo_score FLOAT,
    checks JSONB,
    lcp FLOAT,
    cls FLOAT,
    fid FLOAT,
    page_type TEXT,
    ctr FLOAT,
    impressions INTEGER,
    bounce_rate FLOAT,
    domain TEXT
) RETURNS UUID AS $$
DECLARE
    page_uuid UUID;
    metric_uuid UUID;
    current_time TIMESTAMP WITH TIME ZONE := NOW() AT TIME ZONE 'UTC';
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    -- Upsert metrics
    INSERT INTO page_metrics (
        page_id, seo_score, checks, lcp, cls, fid, page_type,
        ctr, impressions, bounce_rate, domain, dfs_captured_at, ga_captured_at
    ) VALUES (
        page_uuid, seo_score, checks, lcp, cls, fid, page_type,
        ctr, impressions, bounce_rate, domain, current_time, current_time
    )
    ON CONFLICT (page_id) DO UPDATE SET
        seo_score = EXCLUDED.seo_score,
        checks = EXCLUDED.checks,
        lcp = EXCLUDED.lcp,
        cls = EXCLUDED.cls,
        fid = EXCLUDED.fid,
        page_type = EXCLUDED.page_type,
        ctr = EXCLUDED.ctr,
        impressions = EXCLUDED.impressions,
        bounce_rate = EXCLUDED.bounce_rate,
        domain = EXCLUDED.domain,
        dfs_captured_at = EXCLUDED.dfs_captured_at,
        ga_captured_at = EXCLUDED.ga_captured_at
    RETURNING id INTO metric_uuid;
    
    RETURN metric_uuid;
END;
$$ LANGUAGE plpgsql; 