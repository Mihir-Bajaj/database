-- Get page local plan by page_id
CREATE OR REPLACE FUNCTION get_page_local_plan(
    p_page_id UUID
)
RETURNS TABLE (
    id UUID,
    plan_json JSONB,
    generated_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        plp.id,
        plp.plan_json,
        plp.generated_at,
        plp.created_at
    FROM page_local_plans plp
    WHERE plp.page_id = p_page_id
    LIMIT 1;
END;
$$ LANGUAGE plpgsql; 