-- Get pages for keyword planning with impressions filter
CREATE OR REPLACE FUNCTION get_pages_for_keyword_planning_with_impressions()
RETURNS TABLE (
    id UUID,
    url TEXT,
    page_type TEXT,
    clean_text TEXT,
    summary_vec vector(1024)
) AS $$
BEGIN
    RETURN QUERY
    SELECT  p.id,
            p.url,
            p.page_type,
            p.clean_text,
            p.summary_vec
    FROM    pages AS p
    JOIN    page_metrics pm ON p.id = pm.page_id
    WHERE   p.page_type IN ('services','other','case_study','blog')
      AND   pm.impressions > 100
      AND   NOT EXISTS (
        SELECT 1
        FROM   page_local_plans pl
        WHERE  pl.page_id = p.id
          AND  pl.generated_at >= (CURRENT_DATE - INTERVAL '30 days')
      )
    ORDER BY pm.impressions DESC;
END;
$$ LANGUAGE plpgsql;
