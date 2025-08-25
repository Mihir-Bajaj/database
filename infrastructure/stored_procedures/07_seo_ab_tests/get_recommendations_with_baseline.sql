-- Get recommendations with baseline metrics (modern schema equivalent)
CREATE OR REPLACE FUNCTION get_recommendations_with_baseline()
RETURNS TABLE (
    url TEXT,
    page_type TEXT,
    issues JSONB,
    recommendations JSONB,
    baseline_id UUID
) AS $$
BEGIN
    RETURN QUERY
    WITH latest_metrics AS (
        SELECT DISTINCT ON (page_id) id, page_id
        FROM page_metrics
        ORDER BY page_id, created_at DESC
    )
    SELECT p.url, p.page_type,
           sr.issues, sr.recommendations,
           lm.id AS baseline_id
    FROM seo_recommendations sr
    JOIN pages p ON p.id = sr.page_id
    LEFT JOIN latest_metrics lm ON lm.page_id = sr.page_id
    ORDER BY sr.analyzed_at DESC;
END;
$$ LANGUAGE plpgsql;
