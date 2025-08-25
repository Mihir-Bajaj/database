-- Schema is optional; adjust to yours (e.g., public)
CREATE OR REPLACE FUNCTION public.get_content_plans(
  _page_ids      uuid[]        DEFAULT NULL,      -- filter to specific pages
  _page_type     text          DEFAULT NULL,      -- e.g. 'blog', 'services'
  _updated_since timestamptz   DEFAULT NULL,      -- only plans updated after this
  _search        text          DEFAULT NULL,      -- search title/url/plan_json text
  _latest_only   boolean       DEFAULT TRUE,      -- keep only newest plan per page
  _limit         integer       DEFAULT 200,
  _offset        integer       DEFAULT 0
) RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
WITH ranked AS (
  SELECT
    plp.*,
    ROW_NUMBER() OVER (PARTITION BY plp.page_id ORDER BY plp.generated_at DESC) AS rn
  FROM page_local_plans plp
),
joined AS (
  SELECT
    r.id,
    r.page_id,
    p.url         AS page_url,
    p.title       AS page_title,
    COALESCE(p.page_type, 'unknown') AS page_type,
    GREATEST(r.generated_at, p.markdown_changed, p.last_seen) AS updated_at,
    r.plan_json   AS plan
  FROM ranked r
  JOIN pages  p ON p.id = r.page_id
  WHERE (_latest_only IS FALSE OR r.rn = 1)
    AND (_page_ids      IS NULL OR r.page_id = ANY(_page_ids))
    AND (_page_type     IS NULL OR p.page_type = _page_type)
    AND (_updated_since IS NULL OR GREATEST(r.generated_at, p.markdown_changed, p.last_seen) >= _updated_since)
    AND (
         _search IS NULL
      OR p.title ILIKE '%'||_search||'%'
      OR p.url   ILIKE '%'||_search||'%'
      OR r.plan_json::text ILIKE '%'||_search||'%'
    )
),
paged AS (
  SELECT *
  FROM joined
  ORDER BY updated_at DESC
  LIMIT COALESCE(_limit, 200)
  OFFSET COALESCE(_offset, 0)
)
SELECT COALESCE(
  jsonb_agg(
    jsonb_build_object(
      'id',          id,
      'page_id',     page_id,
      'page_url',    page_url,
      'page_title',  page_title,
      'page_type',   page_type,
      'updated_at',  to_jsonb(updated_at),
      'plan',        plan
    )
  ),
  '[]'::jsonb
)
FROM paged;
$$;
