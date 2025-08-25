CREATE OR REPLACE FUNCTION get_page_by_url(page_url TEXT)
RETURNS TABLE(
    id UUID,
    url TEXT,
    title TEXT,
    clean_text TEXT,
    raw_html TEXT,
    markdown_checksum TEXT,
    markdown_changed TIMESTAMP WITH TIME ZONE,
    metadata JSONB,
    last_seen TIMESTAMP WITH TIME ZONE,
    summary_vec vector(1024),
    embedded_at TIMESTAMP WITH TIME ZONE,
    page_type TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT p.id, p.url, p.title, p.clean_text, p.raw_html, p.markdown_checksum,
           p.markdown_changed, p.metadata, p.last_seen, p.summary_vec, p.embedded_at,
           p.page_type
    FROM pages p
    WHERE p.url = page_url;
END;
$$ LANGUAGE plpgsql; 