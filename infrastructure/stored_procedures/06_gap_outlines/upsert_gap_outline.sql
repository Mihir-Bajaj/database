CREATE OR REPLACE FUNCTION upsert_gap_outline(
    page_url TEXT,
    keyword_text TEXT,
    intent_text TEXT,
    local_modifier_text TEXT,
    competition_text TEXT,
    search_volume_count INTEGER,
    raw_response_data JSONB
) RETURNS UUID AS $$
DECLARE
    page_uuid UUID;
    outline_uuid UUID;
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    -- Upsert gap outline
    INSERT INTO gap_outlines (
        page_id, keyword, intent, local_modifier, competition, search_volume, raw_response
    ) VALUES (
        page_uuid, keyword_text, intent_text, local_modifier_text, competition_text, search_volume_count, raw_response_data
    )
    ON CONFLICT (page_id, keyword) DO UPDATE SET
        intent = EXCLUDED.intent,
        local_modifier = EXCLUDED.local_modifier,
        competition = EXCLUDED.competition,
        search_volume = EXCLUDED.search_volume,
        raw_response = EXCLUDED.raw_response
    RETURNING id INTO outline_uuid;
    
    RETURN outline_uuid;
END;
$$ LANGUAGE plpgsql; 