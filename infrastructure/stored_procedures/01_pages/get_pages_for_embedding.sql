CREATE OR REPLACE FUNCTION get_pages_for_embedding()
RETURNS TABLE(
    id UUID,
    url TEXT,
    clean_text TEXT,
    page_type TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT p.id, p.url, p.clean_text, p.page_type
    FROM pages p
    WHERE 
        -- Never embedded before
        p.embedded_at IS NULL
        OR
        -- Content changed after last embedding
        (p.markdown_changed IS NOT NULL 
         AND p.embedded_at IS NOT NULL 
         AND p.embedded_at < p.markdown_changed)
    ORDER BY p.last_seen DESC;
END;
$$ LANGUAGE plpgsql; 