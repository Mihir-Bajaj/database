CREATE OR REPLACE FUNCTION get_domain_text_target(domain_name TEXT)
RETURNS TABLE(
    id UUID,
    domain TEXT,
    easy_floor FLOAT,
    smooth_floor FLOAT,
    needs_simplication_floor FLOAT,
    sentiment_min FLOAT,
    sentiment_max FLOAT,
    created_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT dtt.id, dtt.domain, dtt.easy_floor, dtt.smooth_floor, dtt.needs_simplication_floor,
           dtt.sentiment_min, dtt.sentiment_max, dtt.created_at
    FROM domain_text_targets dtt
    WHERE dtt.domain = domain_name;
END;
$$ LANGUAGE plpgsql; 