CREATE OR REPLACE FUNCTION get_pending_after_tests()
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
    WHERE sat.fix_applied = TRUE
      AND sat.after_metrics_id IS NULL
      AND NOW() >= sat.applied_at + (
            CASE sat.track 
                WHEN 'A' THEN INTERVAL '7 day'
                WHEN 'B' THEN INTERVAL '28 day'
                ELSE INTERVAL '56 day' 
            END
          );
END;
$$ LANGUAGE plpgsql; 