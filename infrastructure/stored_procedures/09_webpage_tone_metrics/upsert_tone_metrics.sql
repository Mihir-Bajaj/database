CREATE OR REPLACE FUNCTION upsert_tone_metrics(
    page_url TEXT,
    sentiment_compound FLOAT,
    sentiment_positive FLOAT,
    sentiment_negative FLOAT,
    sentiment_neutral FLOAT,
    tone_vector vector(768),
    smog_readability_index FLOAT,
    automated_readability_index FLOAT,
    dale_chall_readability_index FLOAT,
    flesch_kincaid_readability_index FLOAT
) RETURNS UUID AS $$
DECLARE
    page_uuid UUID;
    tone_uuid UUID;
    current_time TIMESTAMP WITH TIME ZONE := NOW();
BEGIN
    -- Get page_id from URL
    SELECT id INTO page_uuid FROM pages WHERE url = page_url;
    
    IF page_uuid IS NULL THEN
        RAISE EXCEPTION 'Page with URL % not found', page_url;
    END IF;
    
    -- Upsert tone metrics
    INSERT INTO webpage_tone_metrics (
        page_id, analyzed_at, sentiment_compound, sentiment_positive, sentiment_negative, sentiment_neutral,
        tone_vector, smog_readability_index, automated_readability_index, dale_chall_readability_index, flesch_kincaid_readability_index
    ) VALUES (
        page_uuid, current_time, sentiment_compound, sentiment_positive, sentiment_negative, sentiment_neutral,
        tone_vector, smog_readability_index, automated_readability_index, dale_chall_readability_index, flesch_kincaid_readability_index
    )
    ON CONFLICT (page_id) DO UPDATE SET
        analyzed_at = EXCLUDED.analyzed_at,
        sentiment_compound = EXCLUDED.sentiment_compound,
        sentiment_positive = EXCLUDED.sentiment_positive,
        sentiment_negative = EXCLUDED.sentiment_negative,
        sentiment_neutral = EXCLUDED.sentiment_neutral,
        tone_vector = EXCLUDED.tone_vector,
        smog_readability_index = EXCLUDED.smog_readability_index,
        automated_readability_index = EXCLUDED.automated_readability_index,
        dale_chall_readability_index = EXCLUDED.dale_chall_readability_index,
        flesch_kincaid_readability_index = EXCLUDED.flesch_kincaid_readability_index
    RETURNING id INTO tone_uuid;
    
    RETURN tone_uuid;
END;
$$ LANGUAGE plpgsql; 