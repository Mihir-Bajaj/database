-- Get pages that need analysis (SEO score < 90 and have checks data)
CREATE OR REPLACE VIEW pages_for_analysis AS
SELECT 
    p.id,
    p.url,
    p.title,
    p.clean_text,
    p.raw_html,
    p.markdown_checksum,
    p.page_type,
    p.last_seen,
    pm.ctr,
    pm.impressions,
    pm.bounce_rate,
    pm.ga_captured_at,
    pm.seo_score,
    pm.checks,
    pm.lcp,
    pm.cls,
    pm.fid
FROM pages p
INNER JOIN (
    SELECT 
        page_id,
        ctr,
        impressions,
        bounce_rate,
        ga_captured_at,
        seo_score,
        checks,
        ROW_NUMBER() OVER (PARTITION BY page_id ORDER BY created_at DESC) as rn
    FROM page_metrics
) pm ON p.id = pm.page_id AND pm.rn = 1
WHERE pm.seo_score < 90 
  AND pm.checks IS NOT NULL 
  AND pm.checks != '{}'
  AND pm.checks != '[]'
ORDER BY pm.seo_score ASC;
