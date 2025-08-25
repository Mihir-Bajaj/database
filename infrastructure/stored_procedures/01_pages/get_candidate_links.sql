-- Get candidate links for internal linking (vector similarity)
CREATE OR REPLACE FUNCTION get_candidate_links(
    p_page_id UUID,
    p_summary_vec vector(1024),
    p_limit INTEGER DEFAULT 5
)
RETURNS TABLE (
    url TEXT,
    title TEXT,
    similarity FLOAT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        p.url,
        p.title,
        (p.summary_vec <=> p_summary_vec) as similarity
    FROM pages p
    WHERE p.id != p_page_id
      AND p.summary_vec IS NOT NULL
    ORDER BY similarity
    LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;
