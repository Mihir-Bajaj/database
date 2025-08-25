-- Get latest recommendations with baseline metrics for A/B test planning
-- Replaces the complex query that referenced webpage_metrics_history
CREATE OR REPLACE FUNCTION get_latest_recommendations_with_baseline()
RETURNS TABLE (
    url TEXT,
    page_type TEXT,
    issues JSONB,
    recommendations JSONB,
    baseline_metrics_id UUID
) AS $$
BEGIN
    RETURN QUERY
    WITH latest_metrics AS (
        SELECT DISTINCT ON (p.url) 
            p.url,
            pm.id as metrics_id,
            pm.page_type,
            pm.created_at
        FROM pages p
        JOIN page_metrics pm ON p.latest_snapshot = pm.id
        ORDER BY p.url, pm.created_at DESC
    )
    SELECT 
        p.url,
        lm.page_type,
        sr.issues,
        sr.recommendations,
        lm.metrics_id as baseline_metrics_id
    FROM seo_recommendations sr
    JOIN pages p ON p.id = sr.page_id
    JOIN latest_metrics lm ON lm.url = p.url
    ORDER BY sr.analyzed_at DESC;
END;
$$ LANGUAGE plpgsql; 