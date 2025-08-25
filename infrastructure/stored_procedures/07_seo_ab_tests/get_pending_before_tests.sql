CREATE OR REPLACE FUNCTION get_pending_before_tests()
RETURNS TABLE(
    id UUID,
    page_id UUID,
    url TEXT,
    issue TEXT,
    test_group TEXT,
    page_type TEXT,
    recommendation TEXT,
    track TEXT,
    is_singleton BOOLEAN,
    urgency INTEGER,
    time_to_fix INTEGER,
    impacts_json JSONB
) AS $$
BEGIN
    RETURN QUERY
    SELECT sat.id, sat.page_id, p.url, sat.issue, sat.test_group, sat.page_type,
           sat.recommendation, sat.track, sat.is_singleton, sat.urgency, sat.time_to_fix, sat.impacts_json
    FROM seo_ab_tests sat
    JOIN pages p ON sat.page_id = p.id
    WHERE sat.before_metrics_id IS NULL;
END;
$$ LANGUAGE plpgsql; 