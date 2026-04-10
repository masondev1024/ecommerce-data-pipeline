# 🚀 AI 기반 이커머스 데이터 인텔리전스 파이프라인 구축 프로젝트

## 1. 프로젝트 개요
- **목표**: 대규모 이커머스 데이터셋과 실시간 웹 데이터를 결합하여, AI 분석이 가미된 비즈니스 인사이트 대시보드를 구축하고 상용화 가능한 수준의 데이터 공급망을 설계함.
- **핵심 가치**: 데이터 신뢰성 확보(QA), 비용 효율적 클라우드 운영, LLM을 활용한 비정형 데이터 자산화.

## 2. Tech Stack
- **Language**: Python (FastAPI/Pandas/Selenium)
- **Database**: PostgreSQL (Managed on AWS RDS)
- **Infrastructure**: AWS (EC2, S3, RDS, Lambda), Docker
- **AI/LLM**: Claude 3.5 Sonnet (Review Analysis), Scikit-learn (Forecasting)
- **Orchestration**: Apache Airflow 또는 GitHub Actions (Batch Job)

## 3. 상세 아키텍처 및 진행 순서

### Phase 1: 기반 인프라 구축 및 데이터 수집 (E)
1. **Docker 기반 로컬 개발 환경**: PostgreSQL과 PgAdmin을 Docker Compose로 구성.
2. **하이브리드 데이터 수집**: 
   - Kaggle (Olist 데이터셋) 등 대규모 정적 데이터 확보.
   - Selenium을 활용한 실시간 환율 및 경쟁사 가격 정보 스크래핑 모듈 개발.
3. **AWS 마이그레이션**: Terraform을 사용하여 VPC, EC2, RDS 인프라 자동 생성.

### Phase 2: AI 기반 데이터 변환 및 정제 (T)
1. **LLM 파이프라인 연동**: Claude MCP 또는 API를 호출하여 고객 리뷰 감성 분석 및 핵심 키워드 추출.
2. **데이터 클렌징**: SQL 및 Pandas를 활용하여 중복 제거, 결측치 처리, 데이터 타입 최적화.
3. **ML 모델 적용**: 부트캠프에서 학습한 시계열 예측 모델을 적용하여 '재고 부족 위험' 칼럼 생성.

### Phase 3: 데이터 적재 및 품질 관리 (L)
1. **PostgreSQL 최적화**: 인덱싱 전략(B-Tree, GIN) 수립 및 파티셔닝 적용.
2. **Data QA**: 데이터 적재 후 스키마 일치 여부 및 수량 검증 자동화 (Python 스크립트).

### Phase 4: 상용화 및 가시화 (Service)
1. **API 서버 구축**: FastAPI를 사용하여 적재된 데이터를 서빙하는 엔드포인트 개발.
2. **대시보드**: Streamlit 또는 BI 도구(MSTR 경력 활용)를 연결하여 실시간 비즈니스 지표 가시화.
3. **상용화 전략**: Claude를 활용하여 매일 아침 '판매 요약 보고서'를 생성하고 이메일/Slack으로 발송하는 자동화 유틸리티 구축.

## 4. 차별화 포인트 (Interview Focus)
- "단순 크롤링이 아닌, 외부 변화에 강건한(Robust) 데이터 파이프라인 설계 경험"
- "LLM을 실제 데이터 파이프라인의 가공 단계에 적용하여 비정형 데이터를 정형화한 사례"
- "AWS 비용을 30% 절감하기 위한 아키텍처 설계 의사결정 과정"


### 🛡️ Infrastructure & Security Strategy
- **Network**: Custom VPC 구성 (Public/Private Subnet 분리)
- **Database Security**: RDS를 Private Subnet에 격리하여 외부 직접 노출 차단.
- **Cost Optimization**: 
  - 불필요한 NAT Gateway 대신 Public EC2를 활용한 데이터 수집.
  - 관리자 접근은 AWS SSM Session Manager를 통한 포트 포워딩 활용 (Bastion Public IP 비용 절감).
- **Traffic Control**: Security Group을 활용한 최소 권한 원칙(Principle of Least Privilege) 적용.