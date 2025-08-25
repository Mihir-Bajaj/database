CREATE OR REPLACE FUNCTION get_all_pages()
RETURNS TABLE(
    id UUID,
    url TEXT,
    title TEXT,
    clean_text TEXT,
    raw_html TEXT,
    markdown_checksum TEXT,
    markdown_changed TIMESTAMPTZ,
    last_seen TIMESTAMPTZ,
    metadata JSONB,
    page_type TEXT,
    embedded_at TIMESTAMPTZ,
    summary_vec vector(1024)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        p.id,
        p.url,
        p.title,
        p.clean_text,
        p.raw_html,
        p.markdown_checksum,
        p.markdown_changed,
        p.last_seen,
        p.metadata,
        p.page_type,
        p.embedded_at,
        p.summary_vec
    FROM pages p
    ORDER BY p.last_seen DESC;
END;
$$ LANGUAGE plpgsql;
