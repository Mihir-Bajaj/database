CREATE OR REPLACE FUNCTION delete_gap_outlines_by_page_id(page_uuid UUID)
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM gap_outlines WHERE page_id = page_uuid;
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql; 