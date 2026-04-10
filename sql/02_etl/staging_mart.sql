-- staging_to_mart_fact.sql
-- Full load 테스트용
BEGIN;

TRUNCATE TABLE mart.fact_user_event;

INSERT INTO mart.fact_user_event (
    event_id,
    event_date,
    event_time,
    user_id,
    session_id,
    event_type,
    product_id,
    order_id,
    price,
    quantity
)
SELECT
    event_id,
    DATE(event_time) AS event_date,
    event_time,
    user_id,
    session_id,
    event_type,
    product_id,
    order_id,
    price,
    quantity
FROM staging.user_event_log_clean;

COMMIT;

-- 검증
SELECT COUNT(*) AS staging_count FROM staging.user_event_log_clean;
SELECT COUNT(*) AS fact_count FROM mart.fact_user_event;
