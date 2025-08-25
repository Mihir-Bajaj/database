-- Get gap links from page local plans for blog pages
-- Used by generate_gap_outlines.py to find content gaps
CREATE OR REPLACE FUNCTION get_gap_links_from_plans()
RETURNS TABLE (
    page_id UUID,
    plan_json JSONB,
    gap_links JSONB
) AS $$
BEGIN
    RETURN QUERY
    SELECT DISTINCT ON (plp.page_id)
        plp.page_id,
        plp.plan_json,
        plp.plan_json->'gap_links' as gap_links
    FROM page_local_plans plp
    JOIN pages p ON p.id = plp.page_id
    JOIN page_metrics pm ON pm.page_id = plp.page_id
    WHERE plp.plan_json->'gap_links' IS NOT NULL
      AND p.page_type = 'blog'
    ORDER BY plp.page_id, pm.created_at DESC, plp.generated_at DESC;
END;
$$ LANGUAGE plpgsql; 