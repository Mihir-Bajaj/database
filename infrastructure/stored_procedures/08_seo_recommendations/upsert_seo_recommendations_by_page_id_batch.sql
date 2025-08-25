-- Upsert SEO recommendations by page_id (matching original code format)
CREATE OR REPLACE FUNCTION upsert_seo_recommendations_by_page_id_batch(
    recommendations_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    rec_record JSONB;
    processed_count INTEGER := 0;
    current_time TIMESTAMP WITH TIME ZONE := NOW() AT TIME ZONE 'UTC';
BEGIN
    FOR rec_record IN SELECT * FROM jsonb_array_elements(recommendations_data)
    LOOP
        -- Upsert recommendations using page_id directly
        INSERT INTO seo_recommendations (page_id, issues, recommendations, analyzed_at)
        VALUES (
            (rec_record->>'page_id')::UUID,
            rec_record->'issues',
            rec_record->'recommendations',
            NOW()
        )
        ON CONFLICT (page_id) DO UPDATE SET
            issues = EXCLUDED.issues,
            recommendations = EXCLUDED.recommendations,
            analyzed_at = NOW();
        
        processed_count := processed_count + 1;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql;
