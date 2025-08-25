CREATE OR REPLACE FUNCTION upsert_domain_text_target(
    domain_name TEXT,
    easy_floor FLOAT,
    smooth_floor FLOAT,
    needs_simplification_floor FLOAT,
    sentiment_min FLOAT,
    sentiment_max FLOAT
) RETURNS UUID AS $$
DECLARE
    target_uuid UUID;
BEGIN
    -- Upsert domain text target
    INSERT INTO domain_text_targets (
        domain, easy_floor, smooth_floor, needs_simplication_floor, 
        sentiment_min, sentiment_max
    ) VALUES (
        domain_name, easy_floor, smooth_floor, needs_simplification_floor,
        sentiment_min, sentiment_max
    )
    ON CONFLICT (domain) DO UPDATE SET
        easy_floor = EXCLUDED.easy_floor,
        smooth_floor = EXCLUDED.smooth_floor,
        needs_simplication_floor = EXCLUDED.needs_simplication_floor,
        sentiment_min = EXCLUDED.sentiment_min,
        sentiment_max = EXCLUDED.sentiment_max
    RETURNING id INTO target_uuid;
    
    RETURN target_uuid;
END;
$$ LANGUAGE plpgsql; 