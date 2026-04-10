--row add
SELECT event_id, COUNT(*) AS cnt
FROM raw.user_event_log_raw
WHERE event_id IN ('E_TEST_0001', 'E_TEST_0002')
GROUP BY event_id
ORDER BY event_id;
--staging
SELECT event_id, updated_at, event_type
FROM staging.user_event_log_clean
WHERE event_id IN ('E_TEST_0001', 'E_TEST_0002')
ORDER BY event_id;

--mart
SELECT event_id, event_date, event_type, price, quantity
FROM mart.fact_user_event
WHERE event_id IN ('E_TEST_0001', 'E_TEST_0002')
ORDER BY event_id;

--raw 삭제
DELETE FROM raw.user_event_log_raw
WHERE event_id IN ('E_TEST_0001', 'E_TEST_0002');

-- 1. bootstrap 보정 1번만
UPDATE public.etl_job_watermark
SET last_successful_updated_at = (
    SELECT COALESCE(MAX(updated_at), TIMESTAMP '1900-01-01')
    FROM staging.user_event_log_clean
)
WHERE job_name = 'raw_to_staging_incremental';

-- 2. 테스트 row 2건 INSERT

-- 3. raw -> staging incremental만 다시 실행
WITH raw_watermark AS (
    SELECT last_successful_updated_at
    FROM public.etl_job_watermark
    WHERE job_name = 'raw_to_staging_incremental'
),
candidate_rows AS (
    SELECT
        r.raw_id,
        r.event_id,
        r.event_time,
        r.updated_at,
        r.user_id,
        r.session_id,
        r.event_type,
        r.product_id,
        r.category_id,
        r.price,
        r.quantity,
        r.order_id,
        r.payment_status,
        r.ingested_at,
        ROW_NUMBER() OVER (
            PARTITION BY r.event_id
            ORDER BY r.updated_at DESC, r.ingested_at DESC, r.raw_id DESC
        ) AS rn
    FROM raw.user_event_log_raw r
    CROSS JOIN raw_watermark w
    WHERE r.is_deleted = FALSE
      AND r.updated_at > w.last_successful_updated_at
),
latest_rows AS (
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
    FROM candidate_rows
    WHERE rn = 1
),
upserted AS (
    INSERT INTO staging.user_event_log_clean (
        event_id, event_time, updated_at, user_id, session_id, event_type,
        product_id, category_id, price, quantity, order_id, payment_status
    )
    SELECT
        event_id, event_time, updated_at, user_id, session_id, event_type,
        product_id, category_id, price, quantity, order_id, payment_status
    FROM latest_rows
    ON CONFLICT (event_id) DO UPDATE
    SET
        event_time = EXCLUDED.event_time,
        updated_at = EXCLUDED.updated_at,
        user_id = EXCLUDED.user_id,
        session_id = EXCLUDED.session_id,
        event_type = EXCLUDED.event_type,
        product_id = EXCLUDED.product_id,
        category_id = EXCLUDED.category_id,
        price = EXCLUDED.price,
        quantity = EXCLUDED.quantity,
        order_id = EXCLUDED.order_id,
        payment_status = EXCLUDED.payment_status
    WHERE staging.user_event_log_clean.updated_at < EXCLUDED.updated_at
    RETURNING updated_at
)
UPDATE public.etl_job_watermark
SET last_successful_updated_at = COALESCE(
    (SELECT MAX(updated_at) FROM upserted),
    last_successful_updated_at
)
WHERE job_name = 'raw_to_staging_incremental';

-- 4. staging -> mart incremental 다시 실행
WITH mart_watermark AS (
    SELECT last_successful_updated_at
    FROM public.etl_job_watermark
    WHERE job_name = 'staging_to_mart_incremental'
),
candidate_rows AS (
    SELECT
        s.event_id,
        s.event_time,
        s.updated_at,
        s.user_id,
        s.session_id,
        s.event_type,
        s.product_id,
        s.order_id,
        s.price,
        s.quantity
    FROM staging.user_event_log_clean s
    CROSS JOIN mart_watermark w
    WHERE s.updated_at > w.last_successful_updated_at
)
INSERT INTO mart.fact_user_event (
    event_id, event_date, event_time, user_id, session_id,
    event_type, product_id, order_id, price, quantity
)
SELECT
    event_id,
    DATE(event_time),
    event_time,
    user_id,
    session_id,
    event_type,
    product_id,
    order_id,
    price,
    quantity
FROM candidate_rows
ON CONFLICT (event_id) DO UPDATE
SET
    event_date = EXCLUDED.event_date,
    event_time = EXCLUDED.event_time,
    user_id = EXCLUDED.user_id,
    session_id = EXCLUDED.session_id,
    event_type = EXCLUDED.event_type,
    product_id = EXCLUDED.product_id,
    order_id = EXCLUDED.order_id,
    price = EXCLUDED.price,
    quantity = EXCLUDED.quantity;