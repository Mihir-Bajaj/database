-- Get page local keywords by page_id
CREATE OR REPLACE FUNCTION get_page_local_keywords(
    p_page_id UUID
)
RETURNS TABLE (
    id UUID,
    keyword TEXT,
    intent TEXT,
    local_modifier TEXT,
    competition TEXT,
    search_volume INTEGER,
    raw_response JSONB,
    kw_vector vector(1024),
    generated_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        plk.id,
        plk.keyword,
        plk.intent,
        plk.local_modifier,
        plk.competition,
        plk.search_volume,
        plk.raw_response,
        plk.kw_vector,
        plk.generated_at
    FROM page_local_keywords plk
    WHERE plk.page_id = p_page_id
    ORDER BY plk.generated_at DESC;
END;
$$ LANGUAGE plpgsql; 