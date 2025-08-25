-- Upsert page local plan
-- Creates or updates a content plan for a page
CREATE OR REPLACE FUNCTION upsert_page_local_plan(
    p_page_id UUID,
    p_plan_json JSONB
)
RETURNS UUID AS $$
DECLARE
    plan_id UUID;
BEGIN
    INSERT INTO page_local_plans (
        page_id,
        plan_json
    ) VALUES (
        p_page_id,
        p_plan_json
    )
    ON CONFLICT (page_id) DO UPDATE SET
        plan_json = EXCLUDED.plan_json,
        generated_at = NOW()
    RETURNING id INTO plan_id;
    
    RETURN plan_id;
END;
$$ LANGUAGE plpgsql; 