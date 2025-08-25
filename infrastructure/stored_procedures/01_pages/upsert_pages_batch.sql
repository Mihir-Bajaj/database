CREATE OR REPLACE FUNCTION upsert_pages_batch(
    pages_data JSONB
) RETURNS INTEGER AS $$
DECLARE
    page_record JSONB;
    processed_count INTEGER := 0;
BEGIN
    FOR page_record IN SELECT * FROM jsonb_array_elements(pages_data)
    LOOP
        -- Upsert page
        INSERT INTO pages (
            url, title, clean_text, raw_html, markdown_checksum, 
            markdown_changed, metadata, last_seen, page_type
        ) VALUES (
            page_record->>'url',
            page_record->>'title',
            page_record->>'clean_text',
            page_record->>'raw_html',
            page_record->>'markdown_checksum',
            COALESCE((page_record->>'markdown_changed')::timestamp, NOW()),
            COALESCE(page_record->'metadata', '{}'::jsonb),
            COALESCE((page_record->>'last_seen')::timestamp, NOW()),
            COALESCE(page_record->>'page_type', 'other')
        )
        ON CONFLICT (url) DO UPDATE SET
            title = EXCLUDED.title,
            clean_text = EXCLUDED.clean_text,
            raw_html = EXCLUDED.raw_html,
            markdown_checksum = EXCLUDED.markdown_checksum,
            -- Only update markdown_changed if checksum changed
            markdown_changed = CASE 
                WHEN pages.markdown_checksum != EXCLUDED.markdown_checksum 
                THEN EXCLUDED.markdown_changed 
                ELSE pages.markdown_changed 
            END,
            metadata = EXCLUDED.metadata,
            last_seen = EXCLUDED.last_seen,
            page_type = EXCLUDED.page_type;
        
        processed_count := processed_count + 1;
    END LOOP;
    
    RETURN processed_count;
END;
$$ LANGUAGE plpgsql; 