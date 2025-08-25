-- Get similar pages using vector similarity search
-- Replaces direct SQL queries in vectors.py
CREATE OR REPLACE FUNCTION get_similar_pages(
    p_query_vector vector(1024),
    p_limit INTEGER DEFAULT 10,
    p_exclude_page_id UUID DEFAULT NULL
)
RETURNS TABLE (
    id UUID,
    url TEXT,
    title TEXT,
    similarity FLOAT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        p.id,
        p.url,
        p.title,
        (p.summary_vec <=> p_query_vector) as similarity
    FROM pages p
    WHERE p.summary_vec IS NOT NULL
      AND (p_exclude_page_id IS NULL OR p.id != p_exclude_page_id)
    ORDER BY similarity
    LIMIT p_limit;
END;
$$ LANGUAGE plpgsql; 