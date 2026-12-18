# 📊 E-commerce SQL Analysis | Week 4
Cohort & Retention Analysis — MySQL 8.0+ 환경에서 사용자 가입 및 구매 데이터를 활용한 코호트 분석, 리텐션 및 재구매 패턴 분석

### 1. Project Overview

3주차에서 학습한 핵심 KPI 및 Funnel Analysis 역량을 바탕으로, 4주차에는 사용자의 가입 시점과 첫 구매 시점을 기준으로 장기적인 사용자 유지율(Retention)과 재구매 패턴을 분석하는 데 집중합니다.

단순히 특정 시점의 활성 사용자 수를 집계하는 것을 넘어, 동일한 시기에 가입하거나 첫 구매를 경험한 사용자 그룹(Cohort)을 구성하고 시간의 흐름에 따라 이들이 얼마나 지속적으로 서비스를 이용하는지 추적하는 것을 목표로 합니다.

이번 주차의 핵심 목표
- 가입 월별·주별 코호트(Cohort) 구성 및 Day 1 / Day 7 / Day 30 Retention 산출
- Classic Retention과 Bracket Retention의 차이 이해 및 구간별 재방문율 비교
- 유입 채널, 주 사용 디바이스, 가입 초기 행동에 따른 사용자 리텐션 차이 분석
- 첫 구매 후 30일 이내 재구매율(Repeat Purchase Retention) 측정
- 사용자별 재방문 주기 및 활성 일수 분포 분석
- Active / Churned / Never Activated 기준의 사용자 생애주기(Lifecycle) 분류
- 가입 후 0일 / 7일 / 30일 누적 ARPU 분석을 통한 코호트별 초기 수익성 비교

---

### 2. Dataset

4주차에서는 3주차와 동일한 5개의 정규화된 가상 이커머스 테이블을 활용합니다.

**Table Description**

| 파일명 | 행 수 | 주요 컬럼 | 역할 |
|---|---:|---|---|
| `users.csv` | 2,000 | `user_id`, `signup_date`, `gender`, `age`, `acquisition_channel`, `primary_device` | 가입자 정보 (가입일, 유입 채널, 주 사용 디바이스) |
| `products.csv` | 30 | `product_id`, `product_name`, `category`, `unit_price` | 상품 정보 (상품 카테고리, 단가) |
| `orders.csv` | 698 | `order_id`, `user_id`, `order_date`, `order_status`, `device_type`, `total_amount` | 주문 정보 (주문일, 완료/취소 상태, 주문 금액) |
| `order_items.csv` | 954 | `order_item_id`, `order_id`, `product_id`, `quantity`, `unit_price` | 주문 상세 품목 (주문별 구매 상품, 수량, 구매 단가) |
| `user_events.csv` | 14,110 | `event_id`, `user_id`, `session_id`, `event_timestamp`, `event_date`, `event_name`, `device_type`, `product_id` | 행동 이벤트 로그 (signup, view_item, add_to_cart, begin_checkout, purchase) |

분석 기준
- 가입 코호트 기준: `users.signup_date`를 기준으로 월별 또는 주별 코호트 구성
- 실제 활동 이벤트 기준: 리텐션 분석 시 가입(`signup`) 이벤트 제외
- Classic Retention: 가입 후 정확히 D1, D7, D30 시점에 활동한 사용자 비율
- Bracket Retention: 가입 후 D1~D7, D8~D14, D15~D30 구간 내 한 번 이상 활동한 사용자 비율
- 구매 리텐션: `COMPLETED` 주문만을 기준으로 첫 구매 및 재구매 여부 판단
- 매출 분석: 가입 후 0일, 7일, 30일 이내 발생한 완료 주문 금액 기준
- 날짜 및 기간 분석: MySQL 8.0+ `DATEDIFF`, `DATE_FORMAT`, `DATE_SUB`, `WEEKDAY` 활용
- 사용 데이터: SQL 학습을 위해 생성한 가상의 이커머스 데이터

---

### 3. Learning Topics

이번 주차는 크게 세 가지 프로덕트 데이터 분석 역량을 집중적으로 학습합니다.

- 1. Cohort 구성 및 Retention 측정

동일한 시기에 가입한 사용자 그룹을 구성하고, 시간이 지남에 따라 해당 그룹의 서비스 이용률이 어떻게 변화하는지 분석하는 방법을 학습합니다.

주요 개념
- 월별 가입 코호트(Monthly Cohort) 및 주별 가입 코호트(Weekly Cohort) 구성
- Classic Retention: D1 / D7 / D30 특정 날짜의 재방문율
- Bracket Retention: D1~D7 / D8~D14 / D15~D30 구간별 재방문율
- Weekly Retention Matrix: Week 0~Week 4 리텐션 매트릭스 구성
- 코호트별 사용자 수(Cohort Size) 대비 실제 재방문 사용자 수 계산

학습 목적
- 단순 DAU/MAU만으로는 파악하기 어려운 사용자 유지율의 시간적 변화를 이해합니다.
- 가입 시점이 다른 사용자 그룹의 리텐션을 동일한 기준으로 비교하고, 시간이 지날수록 사용자 이탈이 어떻게 발생하는지 분석하는 능력을 기릅니다.

- 2. 사용자 세그먼트별 Retention & Repeat Purchase 분석

사용자 전체의 평균 리텐션을 넘어 유입 채널, 디바이스, 초기 행동 및 구매 경험에 따라 사용자 유지율이 어떻게 달라지는지 분석합니다.

주요 개념
- 유입 채널(`acquisition_channel`)별 D1~D30 재방문율 비교
- 주 사용 디바이스(`primary_device`)별 D1~D7 / D8~D30 리텐션 비교
- 가입 당일 장바구니 담기(`add_to_cart`) 경험 여부에 따른 리텐션 차이 분석
- 첫 구매 월 기준 코호트 구성 및 첫 구매 후 30일 이내 재구매율 분석
- `ROW_NUMBER()`를 활용한 사용자별 첫 번째·두 번째 구매 식별

학습 목적
- 어떤 유입 채널이 단순 가입자 확보를 넘어 지속적으로 서비스를 이용하는 사용자를 유입하는지 파악합니다.
- 가입 초기 특정 행동이 장기 리텐션과 연관되어 있는지 검증하고, 재구매 가능성이 높은 사용자 특성을 도출하는 분석 사고력을 기릅니다.

- 3. 사용자 생애주기 및 코호트별 수익성 분석 (MySQL 8.0+)

사용자의 활동 이력과 구매 데이터를 연결하여 현재 사용자 상태를 분류하고, 코호트별 초기 매출 기여도를 분석하는 방법을 학습합니다.

주요 개념 및 함수

| 함수 / 기법 | 기능 | 실무 활용 |
| :--- | :--- | :--- |
| `DATEDIFF` | 두 날짜 사이의 일수 차이 계산 | 가입 후 경과 일수 및 재방문 간격 계산 |
| `DATE_FORMAT` | 날짜를 지정된 형식으로 변환 | 가입 월 및 첫 구매 월별 코호트 구성 |
| `DATE_SUB` + `WEEKDAY` | 날짜를 해당 주 시작일(월요일)로 변환 | 주별 가입 코호트 구성 |
| `FLOOR` | 숫자의 소수점 이하 내림 | 가입 후 경과 일수를 기준으로 Week Index 생성 |
| `LAG()` | 이전 행의 값을 가져오는 윈도우 함수 | 사용자별 이전 방문일과 현재 방문일 사이의 간격 계산 |
| `ROW_NUMBER()` | 그룹 내 행의 순번 부여 | 사용자별 첫 구매 및 두 번째 구매 식별 |
| `MAX(CASE WHEN)` | 조건을 만족하는 데이터의 플래그 생성 | 가입 당일 장바구니 경험 및 리텐션 여부 구분 |
| `SUM() OVER()` | 전체 집계 결과를 기준으로 비중 계산 | 사용자 생애주기 상태별 구성비 산출 |
| `CTE` | 임시 결과 집합을 단계별로 정의 | 코호트, 활동 이력, 구매 데이터를 단계적으로 연결 |

학습 목적
- 사용자별 마지막 활동일을 기준으로 Active / Churned / Never Activated 상태를 분류하고 서비스의 사용자 생애주기를 이해합니다.
- 가입 후 경과 기간별 누적 매출을 코호트 단위로 비교하여 초기 사용자 활성화와 수익성 사이의 관계를 분석합니다.

---

### 4. SQL Practice

총 10개의 실습 문제를 통해 Classic Retention 및 Cohort Matrix부터 세그먼트별 리텐션, 재구매 분석, 사용자 생애주기 및 누적 ARPU 분석까지 단계적으로 적용합니다.

##### Part 1. 기초 Cohort & Retention 분석 (01~03)
- 핵심 학습: 가입 월·주별 코호트 구성 및 Classic / Bracket / Weekly Retention 산출

| No. | Practice | SQL Concepts |
| :---: | :--- | :--- |
| 01 | 가입 월별 코호트 & Day 1 / Day 7 / Day 30 Classic Retention | `CTE`, `DATE_FORMAT`, `DATEDIFF`, `COUNT(DISTINCT)` |
| 02 | Bracket Retention: D1~7, D8~14, D15~30 재방문율 | `CASE WHEN`, `DATEDIFF`, `COUNT(DISTINCT)` |
| 03 | 주간 코호트(Weekly Cohort) Retention 매트릭스 (Week 0~Week 4) | `DATE_SUB`, `WEEKDAY`, `FLOOR`, 조건부 집계 |

---

##### Part 2. 세그먼트별 Retention & Repeat Purchase 분석 (04~07)
- 핵심 학습: 유입 채널·디바이스·가입 초기 행동·첫 구매 경험에 따른 사용자 유지율 및 재구매율 비교

| No. | Practice | SQL Concepts |
| :---: | :--- | :--- |
| 04 | 유입 채널별 1~30일 내 재방문 리텐션 비교 | `CTE`, `INNER JOIN`, `LEFT JOIN`, `COUNT(DISTINCT)` |
| 05 | 주 사용 디바이스(`primary_device`)별 리텐션 차이 분석 | `MAX(CASE WHEN)`, `DATEDIFF`, 조건부 집계 |
| 06 | 아하 모먼트 검증: 첫날 장바구니 담기 경험 여부에 따른 리텐션 | `CTE`, `MAX(CASE WHEN)`, `LEFT JOIN` |
| 07 | 구매(재구매) 리텐션: 첫 구매 후 30일 내 재구매율 | `ROW_NUMBER`, `MIN`, `DATEDIFF`, Self JOIN |

---

##### Part 3. 심화 사용자 행동 & Lifecycle 분석 (08~10)
- 핵심 학습: 사용자별 재방문 주기, 생애주기 상태 분류 및 코호트별 누적 수익성 분석

| No. | Practice | SQL Concepts |
| :---: | :--- | :--- |
| 08 | 사용자별 재방문 주기(간격) 및 활성 일수 분포 | `LAG()`, `DATEDIFF`, `AVG`, `GROUP BY` |
| 09 | 사용자 생애주기 상태 분류 (Active / Churned / Never Activated) | `MAX`, `CASE WHEN`, `SUM() OVER()` |
| 10 | Cohort 누적 ARPU (0일차, 7일 이내, 30일 이내) 추이 | `CTE`, `DATE_FORMAT`, `DATEDIFF`, 조건부 `SUM` |

---

### 5. Business Insight

코호트 및 리텐션 분석 결과를 단순한 재방문율 측정에 그치지 않고, 실제 프로덕트와 CRM 전략 및 사용자 유지 정책에 어떻게 연결할 수 있을지 정리했습니다.

| 분석 결과 | 비즈니스 활용 방향 |
| :--- | :--- |
| 특정 가입 월 코호트의 D1 / D7 / D30 리텐션 저하 | 가입 초기 온보딩 경험 및 핵심 기능 발견 과정 개선 |
| D1~D7 대비 D8~D14 또는 D15~D30 리텐션 급락 | 첫 방문 이후 재방문을 유도할 CRM 메시지, 푸시 알림 및 리마인드 캠페인 설계 |
| 유입 채널별 D1~D30 리텐션 차이 | 단순 가입자 수가 아닌 장기 유지율 기준으로 마케팅 채널의 유입 품질 평가 및 예산 재배분 |
| 특정 디바이스의 낮은 리텐션 | 해당 디바이스 환경의 UX/UI, 접근성 및 서비스 이용 경험 점검 |
| 가입 당일 장바구니 경험 그룹의 높은 리텐션 | 장바구니 담기를 초기 핵심 행동(Aha Moment) 후보로 설정하고 온보딩 과정에서 해당 행동 유도 |
| 첫 구매 후 30일 내 재구매율 저하 | 첫 구매 고객 대상 개인화 추천, 재구매 쿠폰 및 구매 주기 기반 CRM 캠페인 설계 |
| 활성 일수가 적고 재방문 간격이 긴 사용자 증가 | 저활성 사용자 대상 맞춤형 리텐션 캠페인 및 이탈 방지 전략 수립 |
| Never Activated 및 Churned 사용자 비중 증가 | 가입 직후 미활성 사용자와 기존 이탈 사용자를 구분하여 서로 다른 활성화·복귀 전략 적용 |
| 코호트별 D0 / D7 / D30 누적 ARPU 격차 | 초기 구매 전환을 높이는 프로모션 및 상품 추천 전략을 통해 가입 초기 수익성 개선 |

---

##### ! Note: 본 프로젝트에 사용된 모든 데이터는 SQL 학습을 위해 생성한 가상 데이터이며 실제 기업의 거래 데이터가 아닙니다.
