CREATE OR REPLACE FUNCTION upsert_seo_ab_tests_batch(
    tests_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    test_record JSONB;
    page_uuid UUID;
    processed_count INTEGER := 0;
BEGIN
    FOR test_record IN SELECT * FROM jsonb_array_elements(tests_data)
    LOOP
        -- Get page_id from URL
        SELECT id INTO page_uuid FROM pages WHERE url = test_record->>'url';
        
        IF page_uuid IS NOT NULL THEN
            -- Upsert A/B test
            INSERT INTO seo_ab_tests (
                page_id, issue, test_group, page_type, recommendation, track,
                is_singleton, urgency, time_to_fix, impacts_json, before_metrics_id
            ) VALUES (
                page_uuid,
                test_record->>'issue',
                test_record->>'test_group',
                test_record->>'page_type',
                test_record->>'recommendation',
                test_record->>'track',
                COALESCE((test_record->>'is_singleton')::BOOLEAN, FALSE),
                COALESCE((test_record->>'urgency')::INTEGER, 2),
                COALESCE((test_record->>'time_to_fix')::INTEGER, 7),
                COALESCE(test_record->'impacts_json', '{}'::jsonb),
                COALESCE((test_record->>'before_metrics_id')::UUID, NULL)
            )
            ON CONFLICT (page_id, issue, test_group) DO UPDATE SET
                recommendation = EXCLUDED.recommendation,
                track = EXCLUDED.track,
                urgency = EXCLUDED.urgency,
                time_to_fix = EXCLUDED.time_to_fix,
                impacts_json = EXCLUDED.impacts_json,
                before_metrics_id = EXCLUDED.before_metrics_id;
            
            processed_count := processed_count + 1;
        END IF;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 