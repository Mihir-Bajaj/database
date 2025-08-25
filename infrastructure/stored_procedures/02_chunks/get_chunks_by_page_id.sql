CREATE OR REPLACE FUNCTION get_chunks_by_page_id(page_uuid UUID)
RETURNS TABLE(
    id UUID,
    page_id UUID,
    chunk_index INTEGER,
    text TEXT,
    vec vector(1024),
    created_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT c.id, c.page_id, c.chunk_index, c.text, c.vec, c.created_at
    FROM chunks c
    WHERE c.page_id = page_uuid
    ORDER BY c.chunk_index;
END;
$$ LANGUAGE plpgsql; 