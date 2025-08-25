CREATE OR REPLACE FUNCTION upsert_seo_recommendations_batch(
    recommendations_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    rec_record JSONB;
    page_uuid UUID;
    processed_count INTEGER := 0;
    current_time TIMESTAMP WITH TIME ZONE := NOW();
BEGIN
    FOR rec_record IN SELECT * FROM jsonb_array_elements(recommendations_data)
    LOOP
        -- Get page_id from URL
        SELECT id INTO page_uuid FROM pages WHERE url = rec_record->>'url';
        
        IF page_uuid IS NOT NULL THEN
            -- Upsert recommendations
            INSERT INTO seo_recommendations (page_id, issues, recommendations, analyzed_at)
            VALUES (
                page_uuid,
                rec_record->'issues',
                rec_record->'recommendations',
                current_time
            )
            ON CONFLICT (page_id) DO UPDATE SET
                issues = EXCLUDED.issues,
                recommendations = EXCLUDED.recommendations,
                analyzed_at = EXCLUDED.analyzed_at;
            
            processed_count := processed_count + 1;
        END IF;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 