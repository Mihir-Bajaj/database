CREATE OR REPLACE FUNCTION update_test_metrics(
    test_id UUID,
    metrics_id UUID,
    phase TEXT
) RETURNS BOOLEAN AS $$
DECLARE
    updated_count INTEGER;
BEGIN
    IF phase = 'before' THEN
        UPDATE seo_ab_tests 
        SET before_metrics_id = metrics_id
        WHERE id = test_id;
    ELSIF phase = 'after' THEN
        UPDATE seo_ab_tests 
        SET after_metrics_id = metrics_id
        WHERE id = test_id;
    ELSE
        RAISE EXCEPTION 'Invalid phase: %. Must be "before" or "after"', phase;
    END IF;
    
    GET DIAGNOSTICS updated_count = ROW_COUNT;
    RETURN updated_count > 0;
END;
$$ LANGUAGE plpgsql; 