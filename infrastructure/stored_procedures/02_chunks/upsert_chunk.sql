CREATE OR REPLACE FUNCTION upsert_chunk(
    page_url TEXT,
    chunk_index INTEGER,
    chunk_text TEXT,
    chunk_vector vector(1024)
) RETURNS UUID AS $$
DECLARE
    page_uuid UUID;
    chunk_uuid UUID;
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    -- Upsert chunk
    INSERT INTO chunks (page_id, chunk_index, text, vec)
    VALUES (page_uuid, chunk_index, chunk_text, chunk_vector)
    ON CONFLICT (page_id, chunk_index) DO UPDATE SET
        text = EXCLUDED.text,
        vec = EXCLUDED.vec
    RETURNING id INTO chunk_uuid;
    
    RETURN chunk_uuid;
END;
$$ LANGUAGE plpgsql; 