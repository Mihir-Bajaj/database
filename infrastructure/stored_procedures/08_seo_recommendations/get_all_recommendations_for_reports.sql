-- Get all SEO recommendations for generating PDF reports
CREATE OR REPLACE FUNCTION get_all_recommendations_for_reports()
RETURNS TABLE (
    url TEXT,
    page_type TEXT,
    issues JSONB,
    recommendations JSONB,
    analyzed_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        p.url,
        p.page_type,
        sr.issues,
        sr.recommendations,
        sr.analyzed_at
    FROM seo_recommendations sr
    JOIN pages p ON p.id = sr.page_id
    ORDER BY sr.analyzed_at DESC;
END;
$$ LANGUAGE plpgsql;
