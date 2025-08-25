CREATE OR REPLACE FUNCTION upsert_keyword(
    page_url TEXT,
    phrase TEXT,
    embedding vector(1024)
) RETURNS UUID AS $$
DECLARE
    page_uuid UUID;
    keyword_uuid UUID;
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    -- Upsert keyword
    INSERT INTO keywords (page_id, phrase, embedding)
    VALUES (page_uuid, phrase, embedding)
    ON CONFLICT (page_id, phrase) DO UPDATE SET
        embedding = EXCLUDED.embedding
    RETURNING id INTO keyword_uuid;
    
    RETURN keyword_uuid;
END;
$$ LANGUAGE plpgsql; 