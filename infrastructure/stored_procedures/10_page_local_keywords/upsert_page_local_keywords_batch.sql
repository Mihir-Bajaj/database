-- Batch upsert page local keywords
-- Handles multiple keyword insertions for a single page
CREATE OR REPLACE FUNCTION upsert_page_local_keywords_batch(
    p_keywords_data JSONB
)
RETURNS INTEGER AS $$
DECLARE
    keyword_record JSONB;
    inserted_count INTEGER := 0;
BEGIN
    -- Loop through each keyword in the batch
    FOR keyword_record IN SELECT * FROM jsonb_array_elements(p_keywords_data)
    LOOP
        INSERT INTO page_local_keywords (
            page_id,
            keyword,
            intent,
            local_modifier,
            competition,
            search_volume,
            raw_response,
            kw_vector
        ) VALUES (
            (keyword_record->>'page_id')::UUID,
            keyword_record->>'keyword',
            keyword_record->>'intent',
            keyword_record->>'local_modifier',
            keyword_record->>'competition',
            (keyword_record->>'search_volume')::INTEGER,
            keyword_record->'raw_response',
            (keyword_record->>'kw_vector')::vector(1024)
        )
        ON CONFLICT (page_id, keyword) DO UPDATE SET
            intent = EXCLUDED.intent,
            local_modifier = EXCLUDED.local_modifier,
            competition = EXCLUDED.competition,
            search_volume = EXCLUDED.search_volume,
            raw_response = EXCLUDED.raw_response,
            kw_vector = EXCLUDED.kw_vector,
            generated_at = NOW();
        
        inserted_count := inserted_count + 1;
    END LOOP;
    
    RETURN inserted_count;
END;
$$ LANGUAGE plpgsql; 