CREATE OR REPLACE FUNCTION get_latest_metrics_id(page_id UUID)
RETURNS UUID AS $$
DECLARE
    metrics_uuid UUID;
BEGIN
    SELECT id INTO metrics_uuid
    FROM page_metrics 
    WHERE page_id = get_latest_metrics_id.page_id
    ORDER BY created_at DESC 
    LIMIT 1;
    
    RETURN metrics_uuid;
END;
$$ LANGUAGE plpgsql;
