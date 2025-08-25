CREATE OR REPLACE FUNCTION get_pages_needing_dfs()
RETURNS TABLE(
    id UUID,
    url TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT DISTINCT p.id, p.url
    FROM pages p
    WHERE 
        -- Case 1: No page metrics exist for this page (table is empty or no entry for this page)
        NOT EXISTS (
            SELECT 1 FROM page_metrics pm 
            WHERE pm.page_id = p.id
        )
        OR
        -- Case 2: Content has changed since last DFS capture
        EXISTS (
            SELECT 1 FROM page_metrics pm 
            WHERE pm.page_id = p.id 
            AND p.markdown_changed > pm.dfs_captured_at
        )
        OR
        -- Case 3: Regular interval crawl needed (more than 7 days since last capture)
        EXISTS (
            SELECT 1 FROM page_metrics pm 
            WHERE pm.page_id = p.id 
            AND pm.dfs_captured_at < (NOW() - INTERVAL '7 days')
        );
END;
$$ LANGUAGE plpgsql; 