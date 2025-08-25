CREATE OR REPLACE FUNCTION update_page_embedding(
    page_url TEXT,
    page_vector vector(1024)
) RETURNS BOOLEAN AS $$
DECLARE
    updated_count INTEGER;
BEGIN
    UPDATE pages 
    SET summary_vec = page_vector,
        embedded_at = NOW()
    WHERE url = page_url;
    
    GET DIAGNOSTICS updated_count = ROW_COUNT;
    RETURN updated_count > 0;
END;
$$ LANGUAGE plpgsql; 