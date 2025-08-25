CREATE OR REPLACE FUNCTION get_page_metrics(page_id UUID)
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
BEGIN
    RETURN QUERY
    SELECT pm.id, pm.page_id, pm.seo_score, pm.checks, pm.lcp, pm.cls, pm.fid,
           pm.page_type, pm.ctr, pm.impressions, pm.bounce_rate, pm.dfs_captured_at,
           pm.ga_captured_at, pm.domain, pm.created_at
    FROM page_metrics pm
    WHERE pm.page_id = get_page_metrics.page_id
    ORDER BY pm.created_at DESC;
END;
$$ LANGUAGE plpgsql;
