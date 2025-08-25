-- Adjust schema name if you prefer (e.g., public)
CREATE OR REPLACE FUNCTION public.get_dashboard_summary(
  _weeks_back integer DEFAULT NULL  -- e.g. 12 for last 12 weeks; NULL = all
) RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
WITH
-- 1) pages crawled
pages_ct AS (
  SELECT COUNT(*)::bigint AS pages_crawled
  FROM pages
),

-- 2) latest metrics per page (for avg SEO)
latest_metrics AS (
  SELECT DISTINCT ON (pm.page_id)
         pm.page_id,
         pm.seo_score,
         pm.impressions,
         COALESCE(pm.ga_captured_at, pm.dfs_captured_at, pm.created_at) AS ts_latest
  FROM page_metrics pm
  ORDER BY pm.page_id, COALESCE(pm.ga_captured_at, pm.dfs_captured_at, pm.created_at) DESC
),
avg_seo AS (
  SELECT AVG(seo_score)::float8 AS avg_seo_score
  FROM latest_metrics
),

-- 3) new issues in the past 7 days (dedup per issue/page)
new_issues_ct AS (
  SELECT COUNT(*)::bigint AS new_issues
  FROM (
    SELECT DISTINCT issue, page_id
    FROM seo_ab_tests
    WHERE created_at >= now() - interval '7 days'
  ) d
),

-- 4) tests running (fix applied but "after" metrics not yet captured)
tests_running_ct AS (
  SELECT COUNT(*)::bigint AS tests_running
  FROM seo_ab_tests
  WHERE fix_applied = true
    AND after_metrics_id IS NULL
),

-- 5) issue breakdown for pie (distinct pages per issue)
issue_breakdown AS (
  SELECT issue,
         COUNT(DISTINCT page_id)::bigint AS page_count
  FROM seo_ab_tests
  GROUP BY issue
  ORDER BY page_count DESC, issue
),

-- 6) weekly traffic: take latest metric per page/week, then average impressions
traffic_raw AS (
  SELECT
    date_trunc('week', COALESCE(ga_captured_at, dfs_captured_at, created_at))::date AS week_start,
    page_id,
    impressions,
    COALESCE(ga_captured_at, dfs_captured_at, created_at) AS ts
  FROM page_metrics
  WHERE COALESCE(ga_captured_at, dfs_captured_at, created_at) IS NOT NULL
),
traffic_latest_per_page_week AS (
  SELECT t.*
  FROM (
    SELECT tr.*,
           ROW_NUMBER() OVER (
             PARTITION BY tr.page_id, tr.week_start
             ORDER BY tr.ts DESC
           ) AS rn
    FROM traffic_raw tr
  ) t
  WHERE t.rn = 1
),
traffic_weekly AS (
  SELECT
    week_start,
    AVG(impressions)::float8 AS avg_impressions,
    COUNT(*)::bigint AS n_pages
  FROM traffic_latest_per_page_week
  WHERE (_weeks_back IS NULL)
     OR (week_start >= date_trunc('week', now())::date - (_weeks_back || ' weeks')::interval)
  GROUP BY week_start
  ORDER BY week_start
)

SELECT jsonb_build_object(
  'kpis', jsonb_build_object(
    'pages_crawled',   COALESCE((SELECT pages_crawled   FROM pages_ct), 0),
    'avg_seo_score',   COALESCE((SELECT avg_seo_score   FROM avg_seo), 0.0),
    'new_issues',      COALESCE((SELECT new_issues      FROM new_issues_ct), 0),
    'tests_running',   COALESCE((SELECT tests_running   FROM tests_running_ct), 0)
  ),
  'issue_breakdown', COALESCE((
    SELECT jsonb_agg(jsonb_build_object('issue', ib.issue, 'count', ib.page_count))
    FROM issue_breakdown ib
  ), '[]'::jsonb),
  'traffic_weekly', COALESCE((
    SELECT jsonb_agg(
             jsonb_build_object(
               'week_start', tw.week_start,
               'avg_impressions', tw.avg_impressions,
               'n_pages', tw.n_pages
             )
             ORDER BY tw.week_start
           )
    FROM traffic_weekly tw
  ), '[]'::jsonb)
);
$$;
