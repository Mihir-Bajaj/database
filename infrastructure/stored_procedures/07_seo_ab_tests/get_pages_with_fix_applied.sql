CREATE OR REPLACE FUNCTION get_pages_with_fix_applied()
RETURNS TABLE(
    page_id UUID,
    url TEXT,
    title TEXT,
    page_type TEXT,
    test_count BIGINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT DISTINCT 
           p.id as page_id,
           p.url,
           p.title,
           p.page_type,
           COUNT(sat.id) OVER (PARTITION BY p.id) as test_count
    FROM pages p
    JOIN seo_ab_tests sat ON p.id = sat.page_id
    WHERE sat.fix_applied = TRUE
      AND (
          (sat.track = 'A' AND NOW() >= sat.applied_at + INTERVAL '7 day') OR
          (sat.track = 'B' AND NOW() >= sat.applied_at + INTERVAL '28 day') OR
          (sat.track = 'C' AND NOW() >= sat.applied_at + INTERVAL '56 day')
      )
    ORDER BY p.url;
END;
$$ LANGUAGE plpgsql;
