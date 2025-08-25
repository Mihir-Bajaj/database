CREATE OR REPLACE FUNCTION delete_domain_text_target(domain_name TEXT)
RETURNS BOOLEAN AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM domain_text_targets WHERE domain = domain_name;
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count > 0;
END;
$$ LANGUAGE plpgsql; 