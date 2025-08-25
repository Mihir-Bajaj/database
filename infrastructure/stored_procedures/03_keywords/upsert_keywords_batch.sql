CREATE OR REPLACE FUNCTION upsert_keywords_batch(
    page_url TEXT,
    keywords_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    page_uuid UUID;
    keyword_record JSONB;
    processed_count INTEGER := 0;
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    -- Delete existing keywords for this page
    DELETE FROM keywords WHERE page_id = page_uuid;
    
    -- Insert new keywords
    FOR keyword_record IN SELECT * FROM jsonb_array_elements(keywords_data)
    LOOP
        INSERT INTO keywords (page_id, phrase, embedding)
        VALUES (
            page_uuid,
            keyword_record->>'phrase',
            (keyword_record->>'embedding')::vector(1024)
        );
        processed_count := processed_count + 1;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 