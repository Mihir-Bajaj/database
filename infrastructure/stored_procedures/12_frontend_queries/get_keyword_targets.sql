-- Returns a JSON array ready for Keywords.jsx
-- Assumes table page_local_keywords has: id, page_id, keyword, intent, competition, search_volume, created_at
-- and pages has: id, url, title, page_type, ...

CREATE OR REPLACE FUNCTION public.get_keyword_targets(
  _page_urls     text[]    DEFAULT NULL,   -- filter by one or more page URLs (full URLs or paths)
  _intent        text[]    DEFAULT NULL,   -- e.g. ['Informational','Transactional']
  _competition   text[]    DEFAULT NULL,   -- e.g. ['Low','Medium','High']
  _sv_min        integer   DEFAULT NULL,   -- minimum search volume (inclusive)
  _sv_max        integer   DEFAULT NULL,   -- maximum search volume (inclusive)
  _search        text      DEFAULT NULL,   -- substring search across keyword/page/title
  _order         text      DEFAULT 'search_volume_desc',  -- 'search_volume_desc' | 'search_volume_asc' | 'keyword_asc' | 'page_asc'
  _limit         integer   DEFAULT 500,
  _offset        integer   DEFAULT 0
)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
WITH base AS (
  SELECT
    plk.id,
    plk.keyword,
    -- Derive a path/slug from the page URL so it matches your frontend examples.
    -- If pages.url is already a path, this keeps it as-is.
    COALESCE(NULLIF(regexp_replace(p.url, '^https?://[^/]+', ''), ''), p.url) AS page_path,
    -- Normalize intent/competition to Title Case
    INITCAP(LOWER(plk.intent))      AS intent_norm,
    INITCAP(LOWER(plk.competition)) AS competition_norm,
    plk.search_volume::integer      AS search_volume,
    p.url                           AS page_url_full,
    p.title                         AS page_title
  FROM page_local_keywords plk
  JOIN pages p ON p.id = plk.page_id
  WHERE
    -- Filter: page URLs (accept either full absolute URLs or path-only)
    (
      _page_urls IS NULL
      OR EXISTS (
        SELECT 1
        FROM unnest(_page_urls) u(x)
        WHERE
          p.url = x                           -- exact full URL match
          OR COALESCE(NULLIF(regexp_replace(p.url, '^https?://[^/]+', ''), ''), p.url) = x  -- path match
      )
    )
    -- Filter: intent
    AND (
      _intent IS NULL
      OR INITCAP(LOWER(plk.intent)) = ANY (SELECT INITCAP(LOWER(t)) FROM unnest(_intent) AS t)
    )
    -- Filter: competition
    AND (
      _competition IS NULL
      OR INITCAP(LOWER(plk.competition)) = ANY (SELECT INITCAP(LOWER(t)) FROM unnest(_competition) AS t)
    )
    -- Filter: search volume range
    AND (_sv_min IS NULL OR plk.search_volume >= _sv_min)
    AND (_sv_max IS NULL OR plk.search_volume <= _sv_max)
    -- Text search across keyword, page path, and page title
    AND (
      _search IS NULL
      OR plk.keyword ILIKE '%'||_search||'%'
      OR COALESCE(NULLIF(regexp_replace(p.url, '^https?://[^/]+', ''), ''), p.url) ILIKE '%'||_search||'%'
      OR p.title ILIKE '%'||_search||'%'
    )
),
ordered AS (
  SELECT *
  FROM base
  ORDER BY
    CASE WHEN _order = 'search_volume_desc' THEN search_volume END DESC,
    CASE WHEN _order = 'search_volume_asc'  THEN search_volume END ASC,
    CASE WHEN _order = 'keyword_asc'        THEN keyword END ASC,
    CASE WHEN _order = 'page_asc'           THEN page_path END ASC,
    -- stable tiebreakers
    keyword ASC, page_path ASC, id ASC
),
paged AS (
  SELECT * FROM ordered
  LIMIT COALESCE(_limit, 500)
  OFFSET COALESCE(_offset, 0)
)
SELECT COALESCE(
  jsonb_agg(
    jsonb_build_object(
      'id',            id,
      'keyword',       keyword,
      'page',          page_path,       -- exactly what your React page expects
      'intent',        intent_norm,
      'competition',   competition_norm,
      'search_volume', search_volume
    )
  ),
  '[]'::jsonb
)
FROM paged;
$$;
