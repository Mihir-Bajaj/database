CREATE OR REPLACE FUNCTION upsert_seo_recommendation(
    page_url TEXT,
    issues JSONB,
    recommendations JSONB
) RETURNS UUID AS $$
DECLARE
    page_uuid UUID;
    rec_uuid UUID;
    current_time TIMESTAMP WITH TIME ZONE := NOW();
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    -- Upsert recommendations
    INSERT INTO seo_recommendations (page_id, issues, recommendations, analyzed_at)
    VALUES (page_uuid, issues, recommendations, current_time)
    ON CONFLICT (page_id) DO UPDATE SET
        issues = EXCLUDED.issues,
        recommendations = EXCLUDED.recommendations,
        analyzed_at = EXCLUDED.analyzed_at
    RETURNING id INTO rec_uuid;
    
    RETURN rec_uuid;
END;
$$ LANGUAGE plpgsql; 