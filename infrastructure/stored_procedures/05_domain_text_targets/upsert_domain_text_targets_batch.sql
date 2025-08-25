CREATE OR REPLACE FUNCTION upsert_domain_text_targets_batch(
    targets_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    target_record JSONB;
    processed_count INTEGER := 0;
BEGIN
    FOR target_record IN SELECT * FROM jsonb_array_elements(targets_data)
    LOOP
        -- Upsert domain text target
        INSERT INTO domain_text_targets (
            domain, easy_floor, smooth_floor, needs_simplication_floor, 
            sentiment_min, sentiment_max
        ) VALUES (
            target_record->>'domain',
            (target_record->>'easy_floor')::FLOAT,
            (target_record->>'smooth_floor')::FLOAT,
            (target_record->>'needs_simplification_floor')::FLOAT,
            (target_record->>'sentiment_min')::FLOAT,
            (target_record->>'sentiment_max')::FLOAT
        )
        ON CONFLICT (domain) DO UPDATE SET
            easy_floor = EXCLUDED.easy_floor,
            smooth_floor = EXCLUDED.smooth_floor,
            needs_simplication_floor = EXCLUDED.needs_simplication_floor,
            sentiment_min = EXCLUDED.sentiment_min,
            sentiment_max = EXCLUDED.sentiment_max;
        
        processed_count := processed_count + 1;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 