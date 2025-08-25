CREATE OR REPLACE FUNCTION upsert_page_metrics_dfs_batch(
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
            -- Try to update existing record - only update DFS fields, explicitly set GA fields to NULL
            UPDATE page_metrics SET
                seo_score = COALESCE((update_record->>'seo_score')::FLOAT, seo_score),
                checks = COALESCE(update_record->'checks', checks),
                lcp = COALESCE((update_record->>'lcp')::FLOAT, lcp),
                cls = COALESCE((update_record->>'cls')::FLOAT, cls),
                fid = COALESCE((update_record->>'fid')::FLOAT, fid),
                page_type = COALESCE(update_record->>'page_type', page_type),
                domain = COALESCE(update_record->>'domain', domain),
                dfs_captured_at = NOW(),
                -- Explicitly set GA fields to NULL for DFS updates
                ctr = NULL,
                impressions = NULL,
                bounce_rate = NULL,
                ga_captured_at = NULL
            WHERE page_id = page_uuid;
            
            -- If no rows were updated, insert new record
            IF NOT FOUND THEN
                INSERT INTO page_metrics (
                    page_id, seo_score, checks, lcp, cls, fid, page_type, domain, dfs_captured_at
                    -- GA fields intentionally omitted - will be NULL
                ) VALUES (
                    page_uuid,
                    (update_record->>'seo_score')::FLOAT,
                    update_record->'checks',
                    (update_record->>'lcp')::FLOAT,
                    (update_record->>'cls')::FLOAT,
                    (update_record->>'fid')::FLOAT,
                    update_record->>'page_type',
                    update_record->>'domain',
                    NOW()
                    -- GA fields will be NULL by default
                );
            END IF;
            
            processed_count := processed_count + 1;
        END IF;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 