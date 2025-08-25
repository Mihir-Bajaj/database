CREATE OR REPLACE FUNCTION get_keywords_by_page_id(page_uuid UUID)
RETURNS TABLE(
    id UUID,
    page_id UUID,
    phrase TEXT,
    embedding vector(1024),
    created_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT k.id, k.page_id, k.phrase, k.embedding, k.created_at
    FROM keywords k
    WHERE k.page_id = page_uuid
    ORDER BY k.phrase;
END;
$$ LANGUAGE plpgsql; 