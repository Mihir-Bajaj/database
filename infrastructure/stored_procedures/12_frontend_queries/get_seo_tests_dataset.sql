CREATE OR REPLACE FUNCTION public.get_seo_tests_dataset(
  _issues      text[]    DEFAULT NULL,             -- filter by issues
  _page_types  text[]    DEFAULT NULL,             -- filter by page types
  _tracks      text[]    DEFAULT NULL,             -- filter by tracks ('A','B','C')
  _kind        text      DEFAULT NULL,             -- 'ab' | 'singleton' | NULL = all
  _search      text      DEFAULT NULL,             -- ILIKE on url/issue/recommendation
  _order       text      DEFAULT 'urgency',        -- 'urgency' | 'ttf' | 'issue'
  _limit       integer   DEFAULT 2000,
  _offset      integer   DEFAULT 0
)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
WITH base AS (
  SELECT
    t.id,
    t.page_id,
    t.issue,
    LOWER(t.test_group)       AS test_group_raw,
    t.page_type,
    t.recommendation,
    t.track,
    t.is_singleton,
    t.urgency,                -- numeric (e.g., 1=High,2=Med,3=Low)
    t.time_to_fix             AS ttf_days,
    p.url
  FROM seo_ab_tests t
  JOIN pages p ON p.id = t.page_id
  WHERE (_issues     IS NULL OR t.issue     = ANY(_issues))
    AND (_page_types IS NULL OR t.page_type = ANY(_page_types))
    AND (_tracks     IS NULL OR t.track     = ANY(_tracks))
    AND (
          _search IS NULL
       OR p.url ILIKE '%'||_search||'%'
       OR t.issue ILIKE '%'||_search||'%'
       OR t.recommendation ILIKE '%'||_search||'%'
    )
),
-- Determine whether each (issue, page_type) constitutes an A/B test (has both control and variant)
group_kinds AS (
  SELECT
    issue,
    page_type,
    BOOL_OR(test_group_raw = 'control') AS has_control,
    BOOL_OR(test_group_raw = 'variant') AS has_variant
  FROM base
  GROUP BY issue, page_type
),
-- Apply singleton labeling at group level (or if row is explicitly is_singleton)
labeled AS (
  SELECT
    b.url,
    b.issue,
    CASE
      WHEN b.is_singleton OR NOT (g.has_control AND g.has_variant)
        THEN 'singleton'
      ELSE b.test_group_raw
    END AS test_group,
    b.page_type,
    b.recommendation,
    b.urgency,
    b.ttf_days,
    (g.has_control AND g.has_variant) AS is_ab_group
  FROM base b
  JOIN group_kinds g
    ON g.issue = b.issue AND g.page_type = b.page_type
),
-- Optional filter for kind
filtered AS (
  SELECT *
  FROM labeled
  WHERE
    (_kind IS NULL)
    OR (_kind = 'ab' AND is_ab_group = TRUE)
    OR (_kind = 'singleton' AND is_ab_group = FALSE)
),
ordered AS (
  SELECT *
  FROM filtered
  ORDER BY
    -- urgency: lower number (1) = higher priority
    CASE WHEN _order = 'urgency' THEN urgency END ASC,
    CASE WHEN _order = 'urgency' THEN ttf_days END ASC,
    CASE WHEN _order = 'ttf'     THEN ttf_days END ASC,
    CASE WHEN _order = 'issue'   THEN issue END ASC,
    CASE WHEN _order = 'issue'   THEN page_type END ASC,
    -- stable tie-breakers
    issue ASC, page_type ASC, url ASC
),
paged AS (
  SELECT * FROM ordered
  LIMIT COALESCE(_limit, 2000)
  OFFSET COALESCE(_offset, 0)
)
SELECT COALESCE(
  jsonb_agg(
    jsonb_build_object(
      'url',            url,
      'issue',          issue,
      'test_group',     test_group,
      'page_type',      page_type,
      'recommendation', recommendation,
      'urgency',        urgency,
      'ttf_days',       ttf_days
    )
  ),
  '[]'::jsonb
)
FROM paged;
$$;
