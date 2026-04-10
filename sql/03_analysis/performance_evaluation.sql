-- star_schema_benchmark.sql
-- 목적: 성능 비교
-- raw/staging 기반 쿼리와 mart 기반 쿼리를 EXPLAIN ANALYZE로 비교

-- =========================================================
-- A. 상품별 구매 건수
-- raw 기준
-- =========================================================
EXPLAIN ANALYZE
SELECT
    product_id,
    COUNT(*) AS purchase_count
FROM raw.user_event_log_raw
WHERE event_type = 'purchase'
  AND is_deleted = FALSE
  AND product_id IS NOT NULL
GROUP BY product_id
ORDER BY purchase_count DESC, product_id
LIMIT 10;

-- mart 기준
EXPLAIN ANALYZE
SELECT
    f.product_id,
    COUNT(*) AS purchase_count
FROM mart.fact_user_event f
WHERE f.event_type = 'purchase'
  AND f.product_id IS NOT NULL
GROUP BY f.product_id
ORDER BY purchase_count DESC, f.product_id
LIMIT 10;

-- =========================================================
-- B. 브랜드별 구매 건수 (dim join 포함)
-- raw 기준
-- =========================================================
EXPLAIN ANALYZE
SELECT
    p.brand_name,
    COUNT(*) AS purchase_count
FROM raw.user_event_log_raw r
JOIN mart.dim_product p
  ON r.product_id = p.product_id
WHERE r.event_type = 'purchase'
  AND r.is_deleted = FALSE
GROUP BY p.brand_name
ORDER BY purchase_count DESC, p.brand_name;

-- mart 기준
EXPLAIN ANALYZE
SELECT
    p.brand_name,
    COUNT(*) AS purchase_count
FROM mart.fact_user_event f
JOIN mart.dim_product p
  ON f.product_id = p.product_id
WHERE f.event_type = 'purchase'
GROUP BY p.brand_name
ORDER BY purchase_count DESC, p.brand_name;

-- =========================================================
-- C. 회원등급별 구매 금액
-- staging 기준
-- =========================================================
EXPLAIN ANALYZE
SELECT
    u.membership_level,
    SUM(COALESCE(s.price, 0) * COALESCE(s.quantity, 1)) AS sales_amount
FROM staging.user_event_log_clean s
JOIN mart.dim_user u
  ON s.user_id = u.user_id
WHERE s.event_type = 'purchase'
GROUP BY u.membership_level
ORDER BY sales_amount DESC;

-- mart 기준
EXPLAIN ANALYZE
SELECT
    u.membership_level,
    SUM(COALESCE(f.price, 0) * COALESCE(f.quantity, 1)) AS sales_amount
FROM mart.fact_user_event f
JOIN mart.dim_user u
  ON f.user_id = u.user_id
WHERE f.event_type = 'purchase'
GROUP BY u.membership_level
ORDER BY sales_amount DESC;
