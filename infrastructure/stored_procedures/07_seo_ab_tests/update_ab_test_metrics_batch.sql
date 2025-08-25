CREATE OR REPLACE FUNCTION update_ab_test_metrics_batch(
    updates_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    update_record JSONB;
    processed_count INTEGER := 0;
BEGIN
    FOR update_record IN SELECT * FROM jsonb_array_elements(updates_data)
    LOOP
        -- Update test metrics
        IF update_record->>'phase' = 'before' THEN
            UPDATE seo_ab_tests 
            SET before_metrics_id = (update_record->>'metrics_id')::UUID
            WHERE id = (update_record->>'test_id')::UUID;
        ELSIF update_record->>'phase' = 'after' THEN
            UPDATE seo_ab_tests 
            SET after_metrics_id = (update_record->>'metrics_id')::UUID
            WHERE id = (update_record->>'test_id')::UUID;
        END IF;
        
        processed_count := processed_count + 1;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 