-- Get pages with high impressions (> 100) and specific page types
-- Excludes pages that have recent page_local_plans entries
CREATE OR REPLACE FUNCTION get_pages_with_high_impressions(
    p_impressions_threshold INTEGER DEFAULT 100,
    p_page_types TEXT[] DEFAULT ARRAY['services', 'other', 'case_study', 'blog'],
    p_days_threshold INTEGER DEFAULT 30
)
RETURNS TABLE (
    id UUID,
    url TEXT,
    page_type TEXT,
    clean_text TEXT,
    summary_vec vector(1024),
    impressions INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        p.id,
        p.url,
        pm.page_type,
        p.clean_text,
        p.summary_vec,
        pm.impressions
    FROM pages p
    JOIN page_metrics pm ON p.latest_snapshot = pm.id
    WHERE pm.impressions > p_impressions_threshold
      AND pm.page_type = ANY(p_page_types)
      AND NOT EXISTS (
        SELECT 1 FROM page_local_plans plp
        WHERE plp.page_id = p.id
          AND plp.generated_at >= (CURRENT_DATE - INTERVAL '1 day' * p_days_threshold)
      )
    ORDER BY pm.impressions DESC;
END;
$$ LANGUAGE plpgsql; 