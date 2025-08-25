-- Load all stored procedures
-- This script should be run after the schema is created

-- Pages stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/01_pages/upsert_pages_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/01_pages/upsert_page.sql
\i /docker-entrypoint-initdb.d/stored_procedures/01_pages/get_page_by_url.sql
\i /docker-entrypoint-initdb.d/stored_procedures/01_pages/get_pages_for_embedding.sql
\i /docker-entrypoint-initdb.d/stored_procedures/01_pages/update_page_embedding.sql
\i /docker-entrypoint-initdb.d/stored_procedures/01_pages/get_all_pages.sql
\i /docker-entrypoint-initdb.d/stored_procedures/01_pages/get_similar_pages.sql
\i /docker-entrypoint-initdb.d/stored_procedures/01_pages/get_pages_for_keyword_planning_with_impressions.sql
\i /docker-entrypoint-initdb.d/stored_procedures/01_pages/get_candidate_links.sql

-- Chunks stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/02_chunks/upsert_chunks_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/02_chunks/upsert_chunk.sql
\i /docker-entrypoint-initdb.d/stored_procedures/02_chunks/get_chunks_by_page_id.sql
\i /docker-entrypoint-initdb.d/stored_procedures/02_chunks/delete_chunks_by_page_id.sql

-- Keywords stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/03_keywords/upsert_keywords_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/03_keywords/upsert_keyword.sql
\i /docker-entrypoint-initdb.d/stored_procedures/03_keywords/get_keywords_by_page_id.sql
\i /docker-entrypoint-initdb.d/stored_procedures/03_keywords/delete_keywords_by_page_id.sql

-- Page metrics stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/04_page_metrics/upsert_page_metrics_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/04_page_metrics/upsert_page_metrics_dfs_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/04_page_metrics/upsert_page_metrics_by_page_id_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/04_page_metrics/get_latest_metrics_id.sql
\i /docker-entrypoint-initdb.d/stored_procedures/04_page_metrics/upsert_page_metrics_ga_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/04_page_metrics/upsert_page_metrics.sql
\i /docker-entrypoint-initdb.d/stored_procedures/04_page_metrics/get_metrics_by_url.sql
\i /docker-entrypoint-initdb.d/stored_procedures/04_page_metrics/get_page_metrics.sql
\i /docker-entrypoint-initdb.d/stored_procedures/04_page_metrics/get_pages_needing_dfs.sql
\i /docker-entrypoint-initdb.d/stored_procedures/04_page_metrics/get_pages_needing_ga.sql
-- Note: get_pages_for_analysis.sql now creates a VIEW, not a function
\i /docker-entrypoint-initdb.d/stored_procedures/04_page_metrics/get_pages_for_analysis.sql

-- Domain text targets stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/05_domain_text_targets/upsert_domain_text_targets_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/05_domain_text_targets/upsert_domain_text_target.sql
\i /docker-entrypoint-initdb.d/stored_procedures/05_domain_text_targets/get_domain_text_target.sql
\i /docker-entrypoint-initdb.d/stored_procedures/05_domain_text_targets/delete_domain_text_target.sql

-- Gap outlines stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/06_gap_outlines/upsert_gap_outlines_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/06_gap_outlines/upsert_gap_outline.sql
\i /docker-entrypoint-initdb.d/stored_procedures/06_gap_outlines/get_gap_outlines_by_page_id.sql
\i /docker-entrypoint-initdb.d/stored_procedures/06_gap_outlines/get_gap_links_from_plans.sql
\i /docker-entrypoint-initdb.d/stored_procedures/06_gap_outlines/delete_gap_outlines_by_page_id.sql

-- SEO A/B tests stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/07_seo_ab_tests/upsert_seo_ab_tests_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/07_seo_ab_tests/upsert_seo_ab_test.sql
\i /docker-entrypoint-initdb.d/stored_procedures/07_seo_ab_tests/get_ab_tests_by_page_id.sql
\i /docker-entrypoint-initdb.d/stored_procedures/07_seo_ab_tests/get_pending_before_tests.sql
\i /docker-entrypoint-initdb.d/stored_procedures/07_seo_ab_tests/get_pending_after_tests.sql
\i /docker-entrypoint-initdb.d/stored_procedures/07_seo_ab_tests/update_test_metrics.sql
\i /docker-entrypoint-initdb.d/stored_procedures/07_seo_ab_tests/update_ab_test_metrics_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/07_seo_ab_tests/get_recommendations_with_baseline.sql
\i /docker-entrypoint-initdb.d/stored_procedures/07_seo_ab_tests/get_pages_with_fix_applied.sql
\i /docker-entrypoint-initdb.d/stored_procedures/07_seo_ab_tests/get_seo_ab_test.sql

-- SEO recommendations stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/08_seo_recommendations/upsert_seo_recommendations_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/08_seo_recommendations/upsert_seo_recommendations_by_page_id_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/08_seo_recommendations/upsert_seo_recommendation.sql
\i /docker-entrypoint-initdb.d/stored_procedures/08_seo_recommendations/get_recommendations_by_url.sql
\i /docker-entrypoint-initdb.d/stored_procedures/08_seo_recommendations/get_all_recommendations_for_reports.sql
\i /docker-entrypoint-initdb.d/stored_procedures/08_seo_recommendations/delete_recommendations_by_page_id.sql

-- Webpage tone metrics stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/09_webpage_tone_metrics/upsert_tone_metrics_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/09_webpage_tone_metrics/upsert_tone_metrics.sql
\i /docker-entrypoint-initdb.d/stored_procedures/09_webpage_tone_metrics/get_tone_metrics_by_url.sql
\i /docker-entrypoint-initdb.d/stored_procedures/09_webpage_tone_metrics/delete_tone_metrics_by_page_id.sql

-- Page local keywords stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/10_page_local_keywords/upsert_page_local_keywords_batch.sql
\i /docker-entrypoint-initdb.d/stored_procedures/10_page_local_keywords/get_page_local_keywords.sql

-- Page local plans stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/11_page_local_plans/upsert_page_local_plan.sql
\i /docker-entrypoint-initdb.d/stored_procedures/11_page_local_plans/get_page_local_plan.sql

-- Frontend query stored procedures
\i /docker-entrypoint-initdb.d/stored_procedures/12_frontend_queries/get_dashboard_summary.sql
\i /docker-entrypoint-initdb.d/stored_procedures/12_frontend_queries/get_keyword_targets.sql
\i /docker-entrypoint-initdb.d/stored_procedures/12_frontend_queries/get_seo_tests_dataset.sql
\i /docker-entrypoint-initdb.d/stored_procedures/12_frontend_queries/get_content_plans.sql 