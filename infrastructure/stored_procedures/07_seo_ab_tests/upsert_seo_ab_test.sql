CREATE OR REPLACE FUNCTION upsert_seo_ab_test(
    page_url TEXT,
    issue TEXT,
    test_group TEXT,
    page_type TEXT,
    recommendation TEXT,
    track TEXT,
    is_singleton BOOLEAN DEFAULT FALSE,
    urgency INTEGER DEFAULT 2,
    time_to_fix INTEGER DEFAULT 7,
    impacts_json JSONB DEFAULT '{}'::jsonb
) RETURNS UUID AS $$
DECLARE
    page_uuid UUID;
    test_uuid UUID;
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    -- Upsert A/B test
    INSERT INTO seo_ab_tests (
        page_id, issue, test_group, page_type, recommendation, track,
        is_singleton, urgency, time_to_fix, impacts_json
    ) VALUES (
        page_uuid, issue, test_group, page_type, recommendation, track,
        is_singleton, urgency, time_to_fix, impacts_json
    )
    ON CONFLICT (page_id, issue, test_group) DO UPDATE SET
        recommendation = EXCLUDED.recommendation,
        track = EXCLUDED.track,
        urgency = EXCLUDED.urgency,
        time_to_fix = EXCLUDED.time_to_fix,
        impacts_json = EXCLUDED.impacts_json
    RETURNING id INTO test_uuid;
    
    RETURN test_uuid;
END;
$$ LANGUAGE plpgsql; 