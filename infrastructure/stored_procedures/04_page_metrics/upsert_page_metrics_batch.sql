CREATE OR REPLACE FUNCTION upsert_page_metrics_batch(
    metrics_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    metric_record JSONB;
    page_uuid UUID;
    processed_count INTEGER := 0;
BEGIN
    FOR metric_record IN SELECT * FROM jsonb_array_elements(metrics_data)
    LOOP
        -- Get page_id from URL
        SELECT id INTO page_uuid FROM pages WHERE url = metric_record->>'url';
        
        IF page_uuid IS NOT NULL THEN
            -- Upsert metrics - use INSERT with ON CONFLICT DO NOTHING, then UPDATE
            INSERT INTO page_metrics (
                page_id, seo_score, checks, lcp, cls, fid, page_type,
                ctr, impressions, bounce_rate, domain, dfs_captured_at, ga_captured_at
            ) VALUES (
                page_uuid,
                COALESCE((metric_record->>'seo_score')::FLOAT, 0),
                COALESCE(metric_record->'checks', '{}'::jsonb),
                COALESCE((metric_record->>'lcp')::FLOAT, 0),
                COALESCE((metric_record->>'cls')::FLOAT, 0),
                COALESCE((metric_record->>'fid')::FLOAT, 0),
                COALESCE(metric_record->>'page_type', 'unknown'),
                COALESCE((metric_record->>'ctr')::FLOAT, 0),
                COALESCE((metric_record->>'impressions')::INTEGER, 0),
                COALESCE((metric_record->>'bounce_rate')::FLOAT, 0),
                COALESCE(metric_record->>'domain', 'unknown'),
                COALESCE((metric_record->>'dfs_captured_at')::TIMESTAMP WITH TIME ZONE, NOW() AT TIME ZONE 'UTC'),
                COALESCE((metric_record->>'ga_captured_at')::TIMESTAMP WITH TIME ZONE, NOW() AT TIME ZONE 'UTC')
            ) ON CONFLICT DO NOTHING;
            
            -- Update if record exists
            UPDATE page_metrics SET
                seo_score = COALESCE((metric_record->>'seo_score')::FLOAT, seo_score),
                checks = COALESCE(metric_record->'checks', checks),
                lcp = COALESCE((metric_record->>'lcp')::FLOAT, lcp),
                cls = COALESCE((metric_record->>'cls')::FLOAT, cls),
                fid = COALESCE((metric_record->>'fid')::FLOAT, fid),
                page_type = COALESCE(metric_record->>'page_type', page_type),
                ctr = COALESCE((metric_record->>'ctr')::FLOAT, ctr),
                impressions = COALESCE((metric_record->>'impressions')::INTEGER, impressions),
                bounce_rate = COALESCE((metric_record->>'bounce_rate')::FLOAT, bounce_rate),
                domain = COALESCE(metric_record->>'domain', domain),
                dfs_captured_at = COALESCE((metric_record->>'dfs_captured_at')::TIMESTAMP WITH TIME ZONE, dfs_captured_at),
                ga_captured_at = COALESCE((metric_record->>'ga_captured_at')::TIMESTAMP WITH TIME ZONE, ga_captured_at)
            WHERE page_id = page_uuid;
            
            processed_count := processed_count + 1;
        END IF;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 