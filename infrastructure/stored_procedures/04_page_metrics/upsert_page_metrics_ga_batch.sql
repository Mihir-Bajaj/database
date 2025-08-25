CREATE OR REPLACE FUNCTION upsert_page_metrics_ga_batch(
    update_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    update_record JSONB;
    page_uuid UUID;
    processed_count INTEGER := 0;
BEGIN
    FOR update_record IN SELECT * FROM jsonb_array_elements(update_data)
    LOOP
        -- Get page_id from the JSON data (not from URL)
        page_uuid := (update_record->>'page_id')::UUID;
        
        IF page_uuid IS NOT NULL THEN
            -- Try to update existing record
            UPDATE page_metrics SET
                ctr = COALESCE((update_record->>'ctr')::FLOAT, ctr),
                impressions = COALESCE((update_record->>'impressions')::INTEGER, impressions),
                bounce_rate = COALESCE((update_record->>'bounce_rate')::FLOAT, bounce_rate),
                page_type = COALESCE(update_record->>'page_type', page_type),
                domain = COALESCE(update_record->>'domain', domain),
                ga_captured_at = COALESCE((update_record->>'ga_captured_at')::TIMESTAMP WITH TIME ZONE, NOW())
            WHERE page_id = page_uuid;
            
            -- If no rows were updated, insert new record
            IF NOT FOUND THEN
                INSERT INTO page_metrics (
                    page_id, ctr, impressions, bounce_rate, ga_captured_at, page_type, domain
                    -- DFS fields intentionally omitted - will be NULL
                ) VALUES (
                    page_uuid,
                    (update_record->>'ctr')::FLOAT,
                    (update_record->>'impressions')::INTEGER,
                    (update_record->>'bounce_rate')::FLOAT,
                    COALESCE((update_record->>'ga_captured_at')::TIMESTAMP WITH TIME ZONE, NOW()),
                    update_record->>'page_type',
                    update_record->>'domain'
                    -- DFS fields will be NULL by default
                );
            END IF;
            
            processed_count := processed_count + 1;
        END IF;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 