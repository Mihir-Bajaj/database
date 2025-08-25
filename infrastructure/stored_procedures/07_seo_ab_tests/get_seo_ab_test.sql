CREATE OR REPLACE FUNCTION get_seo_ab_test(test_id UUID)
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
    fix_applied BOOLEAN,
    applied_at TIMESTAMP WITH TIME ZONE,
    result_measured_at TIMESTAMP WITH TIME ZONE,
    notes TEXT,
    before_metrics_id UUID,
    after_metrics_id UUID,
    impacts_json JSONB,
    urgency INTEGER,
    time_to_fix INTEGER,
    created_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT sat.id, sat.page_id, p.url, sat.issue, sat.test_group, sat.page_type,
           sat.recommendation, sat.track, sat.is_singleton, sat.fix_applied, sat.applied_at,
           sat.result_measured_at, sat.notes, sat.before_metrics_id, sat.after_metrics_id,
           sat.impacts_json, sat.urgency, sat.time_to_fix, sat.created_at
    FROM seo_ab_tests sat
    JOIN pages p ON sat.page_id = p.id
    WHERE sat.id = test_id;
END;
$$ LANGUAGE plpgsql;
