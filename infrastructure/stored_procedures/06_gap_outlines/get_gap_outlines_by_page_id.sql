CREATE OR REPLACE FUNCTION get_gap_outlines_by_page_id(page_uuid UUID)
RETURNS TABLE(
    id UUID,
    page_id UUID,
    keyword TEXT,
    intent TEXT,
    local_modifier TEXT,
    competition TEXT,
    search_volume INTEGER,
    raw_response JSONB,
    generated_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT go.id, go.page_id, go.keyword, go.intent, go.local_modifier, go.competition,
           go.search_volume, go.raw_response, go.generated_at, go.created_at
    FROM gap_outlines go
    WHERE go.page_id = page_uuid
    ORDER BY go.keyword;
END;
$$ LANGUAGE plpgsql; 