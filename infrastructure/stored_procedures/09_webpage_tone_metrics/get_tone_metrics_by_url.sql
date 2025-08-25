CREATE OR REPLACE FUNCTION get_tone_metrics_by_url(page_url TEXT)
RETURNS TABLE(
    id UUID,
    page_id UUID,
    analyzed_at TIMESTAMP WITH TIME ZONE,
    sentiment_compound FLOAT,
    sentiment_positive FLOAT,
    sentiment_negative FLOAT,
    sentiment_neutral FLOAT,
    tone_vector vector(768),
    smog_readability_index FLOAT,
    automated_readability_index FLOAT,
    dale_chall_readability_index FLOAT,
    flesch_kincaid_readability_index FLOAT,
    created_at TIMESTAMP WITH TIME ZONE
) AS $$
DECLARE
    page_uuid UUID;
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    RETURN QUERY
    SELECT wtm.id, wtm.page_id, wtm.analyzed_at, wtm.sentiment_compound, wtm.sentiment_positive,
           wtm.sentiment_negative, wtm.sentiment_neutral, wtm.tone_vector, wtm.smog_readability_index,
           wtm.automated_readability_index, wtm.dale_chall_readability_index, wtm.flesch_kincaid_readability_index,
           wtm.created_at
    FROM webpage_tone_metrics wtm
    WHERE wtm.page_id = page_uuid;
END;
$$ LANGUAGE plpgsql; 