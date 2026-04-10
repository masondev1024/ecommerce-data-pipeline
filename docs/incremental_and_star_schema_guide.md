# Incremental Load + Star Schema 판단 가이드

## 1. Incremental Load가 현재 프로젝트에 어떻게 들어가는가
기존 방식은 `TRUNCATE 후 전체 재적재`였다.
이건 증분 적재가 아니라 full refresh다.

이번 SQL은 `public.etl_job_watermark`를 기준으로
마지막 성공 시점 이후의 데이터만 반영한다.

### raw -> staging
- `raw.user_event_log_raw.updated_at > watermark`
- 같은 `event_id`가 여러 건이면 최신 `updated_at`만 사용
- `ON CONFLICT (event_id) DO UPDATE` 방식으로 반영

### staging -> mart
- `staging.user_event_log_clean.updated_at > watermark`
- 변경된 이벤트만 `mart.fact_user_event`에 UPSERT

즉, 이제는 전체 재처리 없이 변경분만 반영할 수 있다.

---

## 2. 현재 mart 구조가 Star Schema인가
완전한 형태는 아니지만 **최소한의 Star Schema 형태는 맞다.**

### fact
- `mart.fact_user_event`

### dimensions
- `mart.dim_user`
- `mart.dim_product`

이 구조는
- fact 중심 모델
- user/product 차원 분리
- 분석 쿼리 단순화
라는 점에서 Star Schema라고 볼 수 있다.

다만 엄밀히는 경량 형태다.
아직 없는 것:
- `dim_date`
- 별도 category dimension
- 더 풍부한 measure

따라서 가장 정확한 표현은:
**"최소한의 Star Schema 기반 분석 구조를 구성했다."**

---

## 3. 성능 개선했다고 지금 바로 말해도 되나
아직은 단정하면 안 된다.

왜냐하면:
- 현재 데이터가 작음(약 1.5천 건)
- 작은 데이터에서는 raw/staging/mart 간 실행 시간 차이가 크지 않을 수 있음

그래서 안전한 표현:
- Star Schema 기반으로 분석 쿼리를 단순화했다.
- raw/staging 직접 조회 대신 mart 기준 분석이 가능하도록 구조를 개선했다.

단정 표현은 benchmark 후:
- EXPLAIN ANALYZE 결과 mart 쿼리가 더 단순하고 스캔 범위가 작아 성능상 유리함을 확인했다.

---

## 4. 네 포트폴리오에서 지금 바로 쓸 수 있는 문장
- raw, staging, mart 3계층 구조를 설계하고, staging 단계에서 deduplication을 구현했다.
- mart.fact_user_event와 dim_user, dim_product를 구성해 Star Schema 기반 분석 구조를 만들었다.
- watermark + UPSERT 방식의 incremental load를 적용해 변경 데이터만 반영할 수 있도록 개선했다.
