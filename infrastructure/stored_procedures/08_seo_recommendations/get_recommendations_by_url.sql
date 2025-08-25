CREATE OR REPLACE FUNCTION get_recommendations_by_url(page_url TEXT)
RETURNS TABLE(
    id UUID,
    page_id UUID,
    issues JSONB,
    recommendations JSONB,
    analyzed_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE
) AS $$
DECLARE
    page_uuid UUID;
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    RETURN QUERY
    SELECT sr.id, sr.page_id, sr.issues, sr.recommendations, sr.analyzed_at, sr.created_at
    FROM seo_recommendations sr
    WHERE sr.page_id = page_uuid;
END;
$$ LANGUAGE plpgsql; 