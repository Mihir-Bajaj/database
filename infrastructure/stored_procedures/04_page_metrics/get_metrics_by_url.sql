CREATE OR REPLACE FUNCTION get_metrics_by_url(page_url TEXT)
RETURNS TABLE(
    id UUID,
    page_id UUID,
    seo_score FLOAT,
    checks JSONB,
    lcp FLOAT,
    cls FLOAT,
    fid FLOAT,
    page_type TEXT,
    ctr FLOAT,
    impressions INTEGER,
    bounce_rate FLOAT,
    dfs_captured_at TIMESTAMP WITH TIME ZONE,
    ga_captured_at TIMESTAMP WITH TIME ZONE,
    domain TEXT,
    created_at TIMESTAMP WITH TIME ZONE
) AS $$
DECLARE
    page_uuid UUID;
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    RETURN QUERY
    SELECT pm.id, pm.page_id, pm.seo_score, pm.checks, pm.lcp, pm.cls, pm.fid,
           pm.page_type, pm.ctr, pm.impressions, pm.bounce_rate, pm.dfs_captured_at,
           pm.ga_captured_at, pm.domain, pm.created_at
    FROM page_metrics pm
    WHERE pm.page_id = page_uuid;
END;
$$ LANGUAGE plpgsql; 