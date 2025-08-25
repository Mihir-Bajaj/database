CREATE OR REPLACE FUNCTION get_pages_needing_ga()
RETURNS TABLE(
    id UUID,
    url TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT p.id, p.url
    FROM pages p
    LEFT JOIN page_metrics pm ON p.id = pm.page_id
    WHERE pm.ga_captured_at IS NULL 
       OR pm.ga_captured_at < (NOW() - INTERVAL '8 days');
END;
$$ LANGUAGE plpgsql; 