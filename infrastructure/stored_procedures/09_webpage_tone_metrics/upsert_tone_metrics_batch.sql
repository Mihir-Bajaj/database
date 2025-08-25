CREATE OR REPLACE FUNCTION upsert_tone_metrics_batch(
    metrics_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    metric_record JSONB;
    page_uuid UUID;
    processed_count INTEGER := 0;
    current_time TIMESTAMP WITH TIME ZONE := NOW();
BEGIN
    FOR metric_record IN SELECT * FROM jsonb_array_elements(metrics_data)
    LOOP
        -- Get page_id from URL
        SELECT id INTO page_uuid FROM pages WHERE url = metric_record->>'url';
        
        IF page_uuid IS NOT NULL THEN
            -- Upsert tone metrics
            INSERT INTO webpage_tone_metrics (
                page_id, analyzed_at, sentiment_compound, sentiment_positive, sentiment_negative, sentiment_neutral,
                tone_vector, smog_readability_index, automated_readability_index, dale_chall_readability_index, flesch_kincaid_readability_index
            ) VALUES (
                page_uuid,
                current_time,
                (metric_record->>'sentiment_compound')::FLOAT,
                (metric_record->>'sentiment_positive')::FLOAT,
                (metric_record->>'sentiment_negative')::FLOAT,
                (metric_record->>'sentiment_neutral')::FLOAT,
                (metric_record->>'tone_vector')::vector(768),
                (metric_record->>'smog_readability_index')::FLOAT,
                (metric_record->>'automated_readability_index')::FLOAT,
                (metric_record->>'dale_chall_readability_index')::FLOAT,
                (metric_record->>'flesch_kincaid_readability_index')::FLOAT
            )
            ON CONFLICT (page_id) DO UPDATE SET
                analyzed_at = EXCLUDED.analyzed_at,
                sentiment_compound = EXCLUDED.sentiment_compound,
                sentiment_positive = EXCLUDED.sentiment_positive,
                sentiment_negative = EXCLUDED.sentiment_negative,
                sentiment_neutral = EXCLUDED.sentiment_neutral,
                tone_vector = EXCLUDED.tone_vector,
                smog_readability_index = EXCLUDED.smog_readability_index,
                automated_readability_index = EXCLUDED.automated_readability_index,
                dale_chall_readability_index = EXCLUDED.dale_chall_readability_index,
                flesch_kincaid_readability_index = EXCLUDED.flesch_kincaid_readability_index;
            
            processed_count := processed_count + 1;
        END IF;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 