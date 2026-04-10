-- 스키마 설계

-- PostgreSQL 기준
-- 오늘 목표: 스키마 / 테이블 / 인덱스 생성

BEGIN;

CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS mart;

-- =========================================================
-- RAW: 원본 로그 보관
-- event_id 중복 허용
-- =========================================================
CREATE TABLE IF NOT EXISTS raw.user_event_log_raw (
    raw_id           BIGSERIAL PRIMARY KEY,
    event_id         VARCHAR(50) NOT NULL,
    event_time       TIMESTAMP NOT NULL,
    ingested_at      TIMESTAMP NOT NULL,
    updated_at       TIMESTAMP NOT NULL,
    user_id          VARCHAR(50) NOT NULL,
    session_id       VARCHAR(50) NOT NULL,
    event_type       VARCHAR(30) NOT NULL,
    product_id       VARCHAR(50),
    category_id      VARCHAR(50),
    price            NUMERIC(12,2),
    quantity         INTEGER,
    page_url         TEXT,
    referrer_url     TEXT,
    device_type      VARCHAR(20),
    os_type          VARCHAR(20),
    browser_type     TEXT,
    country_code     VARCHAR(10),
    order_id         VARCHAR(50),
    payment_status   VARCHAR(20),
    is_deleted       BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT chk_raw_event_type
        CHECK (event_type IN (
            'page_view',
            'product_view',
            'search',
            'add_to_cart',
            'purchase',
            'payment_failed'
        )),
    CONSTRAINT chk_raw_payment_status
        CHECK (payment_status IN ('success', 'failed') OR payment_status IS NULL),
    CONSTRAINT chk_raw_price_non_negative
        CHECK (price IS NULL OR price >= 0),
    CONSTRAINT chk_raw_quantity_positive
        CHECK (quantity IS NULL OR quantity > 0)
);

-- =========================================================
-- STAGING: dedup / 최신값 반영
-- =========================================================
CREATE TABLE IF NOT EXISTS staging.user_event_log_clean (
    event_id         VARCHAR(50) PRIMARY KEY,
    event_time       TIMESTAMP NOT NULL,
    updated_at       TIMESTAMP NOT NULL,
    user_id          VARCHAR(50) NOT NULL,
    session_id       VARCHAR(50) NOT NULL,
    event_type       VARCHAR(30) NOT NULL,
    product_id       VARCHAR(50),
    category_id      VARCHAR(50),
    price            NUMERIC(12,2),
    quantity         INTEGER,
    order_id         VARCHAR(50),
    payment_status   VARCHAR(20),
    CONSTRAINT chk_stg_event_type
        CHECK (event_type IN (
            'page_view',
            'product_view',
            'search',
            'add_to_cart',
            'purchase',
            'payment_failed'
        )),
    CONSTRAINT chk_stg_payment_status
        CHECK (payment_status IN ('success', 'failed') OR payment_status IS NULL),
    CONSTRAINT chk_stg_price_non_negative
        CHECK (price IS NULL OR price >= 0),
    CONSTRAINT chk_stg_quantity_positive
        CHECK (quantity IS NULL OR quantity > 0)
);

-- =========================================================
-- MART: 분석용 차원 / 팩트
-- =========================================================
CREATE TABLE IF NOT EXISTS mart.dim_user (
    user_id             VARCHAR(50) PRIMARY KEY,
    signup_date         DATE,
    membership_level    VARCHAR(20)
);

CREATE TABLE IF NOT EXISTS mart.dim_product (
    product_id          VARCHAR(50) PRIMARY KEY,
    product_name        VARCHAR(100) NOT NULL,
    category_id         VARCHAR(50) NOT NULL,
    brand_name          VARCHAR(50),
    list_price          NUMERIC(12,2) NOT NULL,
    CONSTRAINT chk_dim_product_price_non_negative
        CHECK (list_price >= 0)
);

CREATE TABLE IF NOT EXISTS mart.fact_user_event (
    event_id            VARCHAR(50) PRIMARY KEY,
    event_date          DATE NOT NULL,
    event_time          TIMESTAMP NOT NULL,
    user_id             VARCHAR(50) NOT NULL,
    session_id          VARCHAR(50) NOT NULL,
    event_type          VARCHAR(30) NOT NULL,
    product_id          VARCHAR(50),
    order_id            VARCHAR(50),
    price               NUMERIC(12,2),
    quantity            INTEGER,
    CONSTRAINT fk_fact_user
        FOREIGN KEY (user_id) REFERENCES mart.dim_user(user_id),
    CONSTRAINT fk_fact_product
        FOREIGN KEY (product_id) REFERENCES mart.dim_product(product_id),
    CONSTRAINT chk_fact_event_type
        CHECK (event_type IN (
            'page_view',
            'product_view',
            'search',
            'add_to_cart',
            'purchase',
            'payment_failed'
        )),
    CONSTRAINT chk_fact_price_non_negative
        CHECK (price IS NULL OR price >= 0),
    CONSTRAINT chk_fact_quantity_positive
        CHECK (quantity IS NULL OR quantity > 0)
);

-- =========================================================
-- INDEXES
-- =========================================================
CREATE INDEX IF NOT EXISTS idx_raw_event_id
    ON raw.user_event_log_raw(event_id);

CREATE INDEX IF NOT EXISTS idx_raw_event_time
    ON raw.user_event_log_raw(event_time);

CREATE INDEX IF NOT EXISTS idx_raw_updated_at
    ON raw.user_event_log_raw(updated_at);

CREATE INDEX IF NOT EXISTS idx_raw_user_id
    ON raw.user_event_log_raw(user_id);

CREATE INDEX IF NOT EXISTS idx_raw_session_id
    ON raw.user_event_log_raw(session_id);

CREATE INDEX IF NOT EXISTS idx_stg_event_time
    ON staging.user_event_log_clean(event_time);

CREATE INDEX IF NOT EXISTS idx_stg_updated_at
    ON staging.user_event_log_clean(updated_at);

CREATE INDEX IF NOT EXISTS idx_stg_user_id
    ON staging.user_event_log_clean(user_id);

CREATE INDEX IF NOT EXISTS idx_fact_event_date
    ON mart.fact_user_event(event_date);

CREATE INDEX IF NOT EXISTS idx_fact_event_type
    ON mart.fact_user_event(event_type);

CREATE INDEX IF NOT EXISTS idx_fact_user_id
    ON mart.fact_user_event(user_id);

CREATE INDEX IF NOT EXISTS idx_fact_product_id
    ON mart.fact_user_event(product_id);

COMMIT;

-- 생성 확인
-- \dn
-- \dt raw.*
-- \dt staging.*
-- \dt mart.*
