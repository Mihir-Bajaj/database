CREATE OR REPLACE FUNCTION upsert_chunks_batch(
    page_url TEXT,
    chunks_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    page_uuid UUID;
    chunk_record JSONB;
    processed_count INTEGER := 0;
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    -- Delete existing chunks for this page
    DELETE FROM chunks WHERE page_id = page_uuid;
    
    -- Insert new chunks
    FOR chunk_record IN SELECT * FROM jsonb_array_elements(chunks_data)
    LOOP
        INSERT INTO chunks (page_id, chunk_index, text, vec)
        VALUES (
            page_uuid,
            (chunk_record->>'chunk_index')::INTEGER,
            chunk_record->>'text',
            (chunk_record->>'vector')::vector(1024)
        );
        processed_count := processed_count + 1;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 