CREATE OR REPLACE FUNCTION upsert_page(
    page_url TEXT,
    page_title TEXT,
    page_clean_text TEXT,
    page_raw_html TEXT,
    page_markdown_checksum TEXT,
    page_metadata JSONB DEFAULT '{}'::jsonb,
    page_type TEXT DEFAULT NULL
) RETURNS UUID AS $$
DECLARE
    page_uuid UUID;
BEGIN
    INSERT INTO pages (url, title, clean_text, raw_html, markdown_checksum, markdown_changed, metadata, last_seen, page_type)
    VALUES (page_url, page_title, page_clean_text, page_raw_html, page_markdown_checksum, NOW() AT TIME ZONE 'UTC', page_metadata, NOW() AT TIME ZONE 'UTC', page_type)
    ON CONFLICT (url) DO UPDATE SET
        title = EXCLUDED.title,
        clean_text = EXCLUDED.clean_text,
        raw_html = EXCLUDED.raw_html,
        markdown_checksum = EXCLUDED.markdown_checksum,
        markdown_changed = EXCLUDED.markdown_changed,
        metadata = EXCLUDED.metadata,
        last_seen = EXCLUDED.last_seen,
        page_type = EXCLUDED.page_type
    RETURNING id INTO page_uuid;
    
    RETURN page_uuid;
END;
$$ LANGUAGE plpgsql; 