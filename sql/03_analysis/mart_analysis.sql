-- mart_analysis_queries_clean.sql

-- 1) 이벤트 타입별 건수
SELECT
    event_type,
    COUNT(*) AS event_count
FROM mart.fact_user_event
GROUP BY event_type
ORDER BY event_count DESC;

-- 2) 구매 이벤트 수
SELECT COUNT(*) AS purchase_count
FROM mart.fact_user_event
WHERE event_type = 'purchase';

-- 3) 결제 실패 이벤트 수
SELECT COUNT(*) AS payment_failed_count
FROM mart.fact_user_event
WHERE event_type = 'payment_failed';

-- 4) 세션 기준 퍼널
SELECT
    event_type,
    COUNT(DISTINCT session_id) AS session_count
FROM mart.fact_user_event
WHERE event_type IN ('page_view', 'product_view', 'add_to_cart', 'purchase')
GROUP BY event_type
ORDER BY session_count DESC;

-- 5) 사용자 기준 퍼널
SELECT
    event_type,
    COUNT(DISTINCT user_id) AS user_count
FROM mart.fact_user_event
WHERE event_type IN ('page_view', 'product_view', 'add_to_cart', 'purchase')
GROUP BY event_type
ORDER BY user_count DESC;

-- 6) 일자별 이벤트 수
SELECT
    event_date,
    COUNT(*) AS event_count
FROM mart.fact_user_event
GROUP BY event_date
ORDER BY event_date;

-- 7) 상품별 구매 건수 Top 10
SELECT
    product_id,
    COUNT(*) AS purchase_count
FROM mart.fact_user_event
WHERE event_type = 'purchase'
  AND product_id IS NOT NULL
GROUP BY product_id
ORDER BY purchase_count DESC, product_id
LIMIT 10;

-- 8) 퍼널 전환율(세션 기준)
WITH funnel AS (
    SELECT
        COUNT(DISTINCT CASE WHEN event_type = 'page_view' THEN session_id END) AS page_view_sessions,
        COUNT(DISTINCT CASE WHEN event_type = 'product_view' THEN session_id END) AS product_view_sessions,
        COUNT(DISTINCT CASE WHEN event_type = 'add_to_cart' THEN session_id END) AS add_to_cart_sessions,
        COUNT(DISTINCT CASE WHEN event_type = 'purchase' THEN session_id END) AS purchase_sessions
    FROM mart.fact_user_event
)
SELECT
    page_view_sessions,
    product_view_sessions,
    add_to_cart_sessions,
    purchase_sessions,
    ROUND(100.0 * add_to_cart_sessions / NULLIF(product_view_sessions, 0), 2) AS pv_to_cart_rate,
    ROUND(100.0 * purchase_sessions / NULLIF(add_to_cart_sessions, 0), 2) AS cart_to_purchase_rate,
    ROUND(100.0 * purchase_sessions / NULLIF(page_view_sessions, 0), 2) AS pv_to_purchase_rate
FROM funnel;
