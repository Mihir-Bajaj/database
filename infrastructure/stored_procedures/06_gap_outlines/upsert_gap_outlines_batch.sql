CREATE OR REPLACE FUNCTION upsert_gap_outlines_batch(
    outlines_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    outline_record JSONB;
    page_uuid UUID;
    processed_count INTEGER := 0;
BEGIN
    FOR outline_record IN SELECT * FROM jsonb_array_elements(outlines_data)
    LOOP
        -- Use page_id directly from the data (not lookup by URL)
        page_uuid := (outline_record->>'page_id')::UUID;
        
        IF page_uuid IS NOT NULL THEN
            -- Insert gap outline with generated_at timestamp
            INSERT INTO gap_outlines (
                page_id, keyword, intent, local_modifier, competition, search_volume, raw_response, generated_at
            ) VALUES (
                page_uuid,
                outline_record->>'keyword',
                outline_record->>'intent',
                outline_record->>'local_modifier',
                outline_record->>'competition',
                (outline_record->>'search_volume')::INTEGER,
                COALESCE(outline_record->'raw_response', '{}'::jsonb),
                NOW()
            );
            
            processed_count := processed_count + 1;
        END IF;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 