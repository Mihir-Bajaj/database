CREATE OR REPLACE FUNCTION upsert_page_metrics_by_page_id_batch(
    update_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    update_record JSONB;
    page_uuid UUID;
    processed_count INTEGER := 0;
BEGIN
    FOR update_record IN SELECT * FROM jsonb_array_elements(update_data)
    LOOP
        -- Get page_id from the JSON data
        page_uuid := (update_record->>'page_id')::UUID;
        
        IF page_uuid IS NOT NULL THEN
            -- Try to update existing record - handle both DFS and GA fields
            UPDATE page_metrics SET
                seo_score = COALESCE((update_record->>'seo_score')::FLOAT, seo_score),
                checks = COALESCE(update_record->'checks', checks),
                lcp = COALESCE((update_record->>'lcp')::FLOAT, lcp),
                cls = COALESCE((update_record->>'cls')::FLOAT, cls),
                fid = COALESCE((update_record->>'fid')::FLOAT, fid),
                page_type = COALESCE(update_record->>'page_type', page_type),
                ctr = COALESCE((update_record->>'ctr')::FLOAT, ctr),
                impressions = COALESCE((update_record->>'impressions')::INTEGER, impressions),
                bounce_rate = COALESCE((update_record->>'bounce_rate')::FLOAT, bounce_rate),
                domain = COALESCE(update_record->>'domain', domain),
                dfs_captured_at = COALESCE((update_record->>'dfs_captured_at')::TIMESTAMP WITH TIME ZONE, dfs_captured_at),
                ga_captured_at = COALESCE((update_record->>'ga_captured_at')::TIMESTAMP WITH TIME ZONE, ga_captured_at)
            WHERE page_id = page_uuid;
            
            -- If no rows were updated, insert new record
            IF NOT FOUND THEN
                INSERT INTO page_metrics (
                    page_id, seo_score, checks, lcp, cls, fid, page_type,
                    ctr, impressions, bounce_rate, domain, dfs_captured_at, ga_captured_at
                ) VALUES (
                    page_uuid,
                    (update_record->>'seo_score')::FLOAT,
                    update_record->'checks',
                    (update_record->>'lcp')::FLOAT,
                    (update_record->>'cls')::FLOAT,
                    (update_record->>'fid')::FLOAT,
                    update_record->>'page_type',
                    (update_record->>'ctr')::FLOAT,
                    (update_record->>'impressions')::INTEGER,
                    (update_record->>'bounce_rate')::FLOAT,
                    update_record->>'domain',
                    COALESCE((update_record->>'dfs_captured_at')::TIMESTAMP WITH TIME ZONE, NOW()),
                    COALESCE((update_record->>'ga_captured_at')::TIMESTAMP WITH TIME ZONE, NOW())
                );
            END IF;
            
            processed_count := processed_count + 1;
        END IF;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql;
