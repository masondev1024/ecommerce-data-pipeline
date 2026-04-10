-- raw_to_staging_dedup.sql
-- 목적:
-- 1) raw 테이블의 중복 이벤트 제거
-- 2) 같은 event_id 내에서 updated_at이 가장 최신인 1건만 유지
-- 3) is_deleted = false 인 데이터만 staging에 적재

BEGIN;

TRUNCATE TABLE staging.user_event_log_clean;

INSERT INTO staging.user_event_log_clean (
    event_id,
    event_time,
    updated_at,
    user_id,
    session_id,
    event_type,
    product_id,
    category_id,
    price,
    quantity,
    order_id,
    payment_status
)
SELECT
    event_id,
    event_time,
    updated_at,
    user_id,
    session_id,
    event_type,
    product_id,
    category_id,
    price,
    quantity,
    order_id,
    payment_status
FROM (
    SELECT
        raw_id,
        event_id,
        event_time,
        updated_at,
        user_id,
        session_id,
        event_type,
        product_id,
        category_id,
        price,
        quantity,
        order_id,
        payment_status,
        ROW_NUMBER() OVER (
            PARTITION BY event_id
            ORDER BY updated_at DESC, ingested_at DESC, raw_id DESC
        ) AS rn
    FROM raw.user_event_log_raw
    WHERE is_deleted = FALSE
) t
WHERE rn = 1;

COMMIT;

-- 검증 1: raw 전체 건수 vs raw 고유 event_id 건수
SELECT
    COUNT(*) AS raw_total_rows,
    COUNT(DISTINCT event_id) AS raw_distinct_event_id_rows
FROM raw.user_event_log_raw
WHERE is_deleted = FALSE;

-- 검증 2: staging 적재 건수
SELECT COUNT(*) AS staging_rows
FROM staging.user_event_log_clean;

-- 검증 3: 중복 제거가 제대로 되었는지 확인
SELECT
    event_id,
    COUNT(*) AS cnt
FROM staging.user_event_log_clean
GROUP BY event_id
HAVING COUNT(*) > 1;

SELECT COUNT(*) FROM mart.dim_user;
SELECT COUNT(*) FROM mart.dim_product;
SELECT COUNT(*) FROM raw.user_event_log_raw;