-- 1. 핵심 비지니스 KPI 요약 추출

SELECT
	COUNT(DISTINCT U.USER_ID) AS COUNT_USER,
    COUNT(DISTINCT CASE WHEN O.ORDER_STATUS = 'COMPLETED' THEN O.ORDER_ID END)
    AS COUNT_ORDER_COMPLETED,
    COUNT(DISTINCT CASE WHEN O.ORDER_STATUS = 'COMPLETED' THEN O.USER_ID END)
    AS COMPLETED_ORDER_USERS,
    COALESCE(SUM(CASE WHEN O.ORDER_STATUS = 'COMPLETED' THEN O.TOTAL_AMOUNT END), 0) AS REVENUE_AMOUN,
    round(
    SUM(CASE WHEN O.ORDER_STATUS = 'COMPLETED' THEN O.TOTAL_AMOUNT END)
    /
    NULLIF(COUNT(DISTINCT u.user_id), 0)
    , 2)
    AS ARPU,
    round(
    SUM(CASE WHEN O.ORDER_STATUS = 'COMPLETED' THEN O.TOTAL_AMOUNT END)
    /
    NULLIF(COUNT(DISTINCT CASE WHEN O.ORDER_STATUS = 'COMPLETED' THEN u.user_id END), 0)
    , 2)
    as ARPPU
FROM USERS AS U
LEFT JOIN ORDERS AS O
	ON U.USER_ID = O.USER_ID;
    
-- 2. 단계별 사용자 풀 퍼널& 이탈 구간 파악

with user_event as(
	select
		distinct u.user_id,
		count(distinct u.user_id) as singup_users,
		max(case when UE.event_name = 'view_item' then 1 else 0 end) as just_view,
		max(case when UE.event_name = 'add_to_cart' then 1 else 0 end) as add2cart,
		max(case when UE.event_name = 'begin_checkout' then 1 else 0 end) as begin_checkout,
		max(case when UE.event_name = 'purchase' then 1 else 0 end) as purchase
	from users as u
	left join user_events as ue
		on u.user_id = ue.user_id
	group by u.user_id
),
sum_event as (
	select 
		sum(singup_users) as s1,
		sum(just_view) as s2,
		sum(add2cart) as s3,
		sum(begin_checkout) as s4,
		sum(purchase) as s5
	from user_event
)

select
	'1 singup' as step,
    s1 as users,
    100.00 as pct_from_start,
    100.0 as step_cvr
from sum_event
union all
select
	'2 view_item' as step,
    s2 as view_item,
    round(s2/nullif(s1, 0)*100,2) as pct_from_start,
    round(s2/nullif(s1, 0)*100,2) as step_cvr
from sum_event
union all
select
	'3 add2cart' as step,
    s3 as view_item,
    round(s3/nullif(s1, 0)*100,2) as pct_from_start,
    round(s3/nullif(s2, 0)*100,2) as step_cvr
from sum_event
union all
select
	'4 begin_checkout' as step,
    s4 as view_item,
    round(s4/nullif(s1, 0)*100,2) as pct_from_start,
    round(s4/nullif(s3, 0)*100,2) as step_cvr
from sum_event
union all
select
	'5 purchase' as step,
    s5 as view_item,
    round(s5/nullif(s1, 0)*100,2) as pct_from_start,
    round(s5/nullif(s4, 0)*100,2) as step_cvr
from sum_event;

-- 3. 실제 활동 기반 DAU / MAU 및 Stickiness
with user_event as (
select
	distinct user_id, event_date
from user_events
where event_date between '2026-10-01' and '2026-10-31'
),

daily as (
select
	event_date,
	count(distinct user_id) as DAU
from user_event
group by event_date
order by event_date
),

monthly as (
select
	count(distinct user_id) as MAU
from user_event
)

select
	round(avg(d.DAU), 2),
    m.MAU,
    round(avg(d.DAU)/nullif(m.MAU, 0)*100, 2) as Stickiness
from daily d
cross join monthly m
group by m.MAU;

-- 4. 유입 채널별 가입 > 첫 완료 주문 전환율

WITH channel_users AS (
    SELECT
        u.acquisition_channel,
        u.user_id,
        MAX(CASE WHEN o.order_status = 'COMPLETED' THEN 1 ELSE 0 END) AS is_buyer
    FROM users u
    LEFT JOIN orders o
        ON u.user_id = o.user_id
    GROUP BY u.acquisition_channel, u.user_id
)
SELECT
    acquisition_channel,
    COUNT(user_id) AS total_signups,
    SUM(is_buyer) AS converted_buyers,
    ROUND(100.0 * SUM(is_buyer) / NULLIF(COUNT(user_id), 0), 2) AS signup_to_buyer_cvr
FROM channel_users
GROUP BY acquisition_channel
ORDER BY signup_to_buyer_cvr DESC;

-- 5. 디바이스(device_type) 별 세션 퍼널 비교
with session_funnel as (
	select
		session_id,
		device_type,
		max(case when event_name = 'view_item' then 1 else 0 end) as s1,
		max(case when event_name = 'add_to_cart' then 1 else 0 end) as s2,
		max(case when event_name = 'begin_checkout' then 1 else 0 end) as s3,
		max(case when event_name = 'purchase' then 1 else 0 end) as s4
	from user_events
	group by session_id, device_type
)

select
    device_type, sum(s1) as view_count, sum(s2) as a_t_c_count,
    round(sum(s2)/sum(s1)*100, 2) as view_to_cart_pct,
    sum(s3) as checkout_count,
    round(sum(s3)/sum(s2)*100, 2) as cart_to_checkout_pct,
    sum(s4) as purchase_count,
    round(sum(s4)/sum(s3)*100, 2) as checkout_to_pur_pct,
    round(sum(s4)/sum(s1)*100, 2) as overall_cvr_pct
from session_funnel
group by device_type
order by overall_cvr_pct desc;

-- 6. 신규 세션 vs 기존(재방문) 세션 구매전환율 비교

with session_type as (
	select
		ue.session_id,
		CASE
			WHEN ue.event_date = u.signup_date THEN 'New_session'
			else 'Returning_session'
		end as session_group,
        max(case when event_name='view_item' then 1 else 0 end) as has_view,
        max(case when event_name='purchase' then 1 else 0 end) as has_purchase
	from user_events ue
	left join users u
		on ue.user_id= u.user_id
	group by ue.session_id,
		case
			WHEN ue.event_date = u.signup_date THEN 'New_session'
			else 'Returning_session'
		end
)

select
	session_group,
	sum(has_view),
	sum(has_purchase),
    100*sum(has_purchase) / nullif(sum(has_view), 0) as pct_session
from session_type
group by session_group

-- 7. 상품 카테고리별 조회 → 장바구니 전환율
select
    p.category,
    count(case when event_name = 'view_item' then 1 end) as just_view,
    count(case when event_name = 'add_to_cart' then 1 end) as add_cart,
    round(100*count(case when event_name = 'add_to_cart' then 1 end)
    /
    nullif(count(case when event_name = 'view_item' then 1 end),0), 2) as pct_view_to_cart
     
from products p
left join user_events ue
	on ue.product_id = p.product_id
group by p.category
order by pct_view_to_cart desc;

-- 8. 결제 전환 소요 시간(평균 & 중앙값) 분석

WITH session_durations AS (
    SELECT
        device_type,
        TIMESTAMPDIFF(
            SECOND,
            MIN(CASE WHEN event_name = 'view_item' THEN event_timestamp END),
            MAX(CASE WHEN event_name = 'purchase' THEN event_timestamp END)
        ) / 60.0 AS minutes_to_buy
    FROM user_events
    WHERE event_name IN ('view_item', 'purchase')
    GROUP BY session_id, device_type
    HAVING MAX(CASE WHEN event_name = 'purchase' THEN 1 END) = 1
       AND MIN(CASE WHEN event_name = 'view_item' THEN event_timestamp END) IS NOT NULL
),
ranked AS (
    SELECT
        device_type,
        minutes_to_buy,
        ROW_NUMBER() OVER (PARTITION BY device_type ORDER BY minutes_to_buy) AS rn,
        COUNT(*) OVER (PARTITION BY device_type) AS cnt
    FROM session_durations
)
SELECT
    device_type,
    MAX(cnt) AS converted_sessions,
    ROUND(AVG(minutes_to_buy), 2) AS avg_minutes_to_buy,
    ROUND(AVG(CASE WHEN rn IN (FLOOR((cnt + 1) / 2), FLOOR((cnt + 2) / 2)) THEN minutes_to_buy END), 2) AS median_minutes_to_buy
FROM ranked
GROUP BY device_type;

-- 9. 특정 기간 전환율 급락(이상 징후) 추적

WITH oct_chk AS (
    SELECT
        DATE_SUB(event_date, INTERVAL WEEKDAY(event_date) DAY) AS week_start,
        device_type,
        session_id,
        MAX(CASE WHEN event_name = 'begin_checkout' THEN 1 ELSE 0 END) AS chk,
        MAX(CASE WHEN event_name = 'purchase' THEN 1 ELSE 0 END) AS pur
    FROM user_events
    WHERE event_date BETWEEN '2026-10-01' AND '2026-10-31'
      AND event_name IN ('begin_checkout', 'purchase')
    GROUP BY
        DATE_SUB(event_date, INTERVAL WEEKDAY(event_date) DAY),
        device_type,
        session_id
)
SELECT
    week_start,
    device_type,
    SUM(chk) AS checkout_sessions,
    SUM(pur) AS purchase_sessions,
    ROUND(100.0 * SUM(pur) / NULLIF(SUM(chk), 0), 2) AS checkout_to_purchase_pct
FROM oct_chk
GROUP BY week_start, device_type
ORDER BY week_start, device_type;

-- 10. 주문 취소율(CANCELLED) 및 취소 금액 분석
SELECT
    u.acquisition_channel,
    o.device_type,
    COUNT(o.order_id) AS total_orders,
    COUNT(CASE WHEN o.order_status = 'CANCELLED' THEN 1 END) AS cancelled_orders,
    ROUND(
        100.0 * COUNT(CASE WHEN o.order_status = 'CANCELLED' THEN 1 END)
        / NULLIF(COUNT(o.order_id), 0),
        2
    ) AS cancel_rate_pct,
    COALESCE(SUM(CASE WHEN o.order_status = 'CANCELLED' THEN o.total_amount END), 0) AS cancelled_amount
FROM orders o
JOIN users u
    ON o.user_id = u.user_id
GROUP BY u.acquisition_channel, o.device_type
-- ORDER BY cancel_rate_pct DESC, cancelled_amount DESC;
ORDER BY cancel_rate_pct DESC, cancelled_amount DESC;

-- 1. 가입 월별 코호트(cohort) & Day 1 / Day 7 / Day 30 Classic Retention
WITH cohort AS (
    SELECT
        user_id,
        signup_date,
        STR_TO_DATE(DATE_FORMAT(signup_date, '%Y-%m-01'), '%Y-%m-%d') AS cohort_month
    FROM users
),
act AS (
    SELECT DISTINCT
        c.user_id,
        DATEDIFF(e.event_date, c.signup_date) AS day_diff
    FROM cohort c
    JOIN user_events e
        ON c.user_id = e.user_id
    WHERE e.event_name <> 'signup'
      AND DATEDIFF(e.event_date, c.signup_date) IN (1, 7, 30)
)
SELECT
    c.cohort_month,
    COUNT(DISTINCT c.user_id) AS cohort_size,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN a.day_diff = 1 THEN a.user_id END) / NULLIF(COUNT(DISTINCT c.user_id), 0), 2) AS d1_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN a.day_diff = 7 THEN a.user_id END) / NULLIF(COUNT(DISTINCT c.user_id), 0), 2) AS d7_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN a.day_diff = 30 THEN a.user_id END) / NULLIF(COUNT(DISTINCT c.user_id), 0), 2) AS d30_pct
FROM cohort c
LEFT JOIN act a
    ON c.user_id = a.user_id
GROUP BY c.cohort_month
ORDER BY c.cohort_month;

-- 2. Bracket(구간) Retention: D1~7, D8~14, D15~30 재방문율
WITH cohort AS (
    SELECT
        user_id,
        signup_date,
        STR_TO_DATE(DATE_FORMAT(signup_date, '%Y-%m-01'), '%Y-%m-%d') AS cohort_month
    FROM users
),
brackets AS (
    SELECT
        c.user_id,
        CASE
            WHEN DATEDIFF(e.event_date, c.signup_date) BETWEEN 1 AND 7 THEN 'W1_D1_7'
            WHEN DATEDIFF(e.event_date, c.signup_date) BETWEEN 8 AND 14 THEN 'W2_D8_14'
            WHEN DATEDIFF(e.event_date, c.signup_date) BETWEEN 15 AND 30 THEN 'M1_D15_30'
        END AS bracket
    FROM cohort c
    JOIN user_events e
        ON c.user_id = e.user_id
    WHERE e.event_name <> 'signup'
      AND DATEDIFF(e.event_date, c.signup_date) BETWEEN 1 AND 30
)
SELECT
    c.cohort_month,
    COUNT(DISTINCT c.user_id) AS cohort_size,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN b.bracket = 'W1_D1_7' THEN b.user_id END) / NULLIF(COUNT(DISTINCT c.user_id), 0), 2) AS d1_7_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN b.bracket = 'W2_D8_14' THEN b.user_id END) / NULLIF(COUNT(DISTINCT c.user_id), 0), 2) AS d8_14_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN b.bracket = 'M1_D15_30' THEN b.user_id END) / NULLIF(COUNT(DISTINCT c.user_id), 0), 2) AS d15_30_pct
FROM cohort c
LEFT JOIN brackets b
    ON c.user_id = b.user_id
GROUP BY c.cohort_month
ORDER BY c.cohort_month;

-- 3. 주간 코호트(Weekly Cohort) Retention 매트릭스 (Week 0 ~ Week 4)
with cohort_users as (
select distinct
	DATE_SUB(signup_date, INTERVAL weekday(signup_date) DAY) as cohort_week,
    user_id
from users
where signup_date is not null
order by cohort_week
),
user_weeks as(
select
	cu.cohort_week,
    cu.user_id,
    floor(
    datediff(date_sub(ue.event_date, interval weekday(ue.event_date) day), cu.cohort_week)
    / 7
    ) as week_num
from cohort_users cu
left join user_events ue
	on cu.user_id = ue.user_id
where ue.event_date is not null
and floor(
    datediff(date_sub(date(ue.event_date), interval weekday(date(ue.event_date)) day), cu.cohort_week)
    / 7
    ) between 0 and 4
)

select
    cu.cohort_week,
    count(distinct cu.user_id) as cohort_users,
    round(100*count(distinct case when uw.week_num=0 then uw.user_id end) / nullif(count(distinct cu.user_id),0),2) as week_0,
    round(100*count(distinct case when uw.week_num=1 then uw.user_id end) / nullif(count(distinct cu.user_id),0),2) as week_1,
    round(100*count(distinct case when uw.week_num=2 then uw.user_id end) / nullif(count(distinct cu.user_id),0),2) as week_2,
    round(100*count(distinct case when uw.week_num=3 then uw.user_id end) / nullif(count(distinct cu.user_id),0),2) as week_3,
    round(100*count(distinct case when uw.week_num=4 then uw.user_id end) / nullif(count(distinct cu.user_id),0),2) as week_4
from cohort_users cu
left join user_weeks uw
	on cu.user_id = uw.user_id
    and cu.cohort_week = uw.cohort_week
group by cu.cohort_week;

-- 4. 유입 채널별 1~30일 내 재방문 리텐션 비교
WITH retained_30 AS (
    SELECT DISTINCT u.user_id
    FROM users u
    JOIN user_events e
        ON u.user_id = e.user_id
    WHERE e.event_name <> 'signup'
      AND DATEDIFF(e.event_date, u.signup_date) BETWEEN 1 AND 30
)
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id) AS total_users,
    COUNT(DISTINCT r.user_id) AS retained_d1_30_users,
    ROUND(100.0 * COUNT(DISTINCT r.user_id) / NULLIF(COUNT(DISTINCT u.user_id), 0), 2) AS d1_30_retention_pct
FROM users u
LEFT JOIN retained_30 r
    ON u.user_id = r.user_id
GROUP BY u.acquisition_channel
ORDER BY d1_30_retention_pct DESC;
--  5. 주 사용 디바이스(primary_device)별 리텐션 차이 분석
WITH device_ret AS (
    SELECT
        u.user_id,
        MAX(CASE WHEN DATEDIFF(e.event_date, u.signup_date) BETWEEN 1 AND 7 THEN 1 ELSE 0 END) AS r_d1_7,
        MAX(CASE WHEN DATEDIFF(e.event_date, u.signup_date) BETWEEN 8 AND 30 THEN 1 ELSE 0 END) AS r_d8_30
    FROM users u
    LEFT JOIN user_events e
        ON u.user_id = e.user_id
       AND e.event_name <> 'signup'
    GROUP BY u.user_id
)
SELECT
    u.primary_device,
    COUNT(u.user_id) AS users,
    ROUND(100.0 * SUM(dr.r_d1_7) / NULLIF(COUNT(u.user_id), 0), 2) AS d1_7_retention_pct,
    ROUND(100.0 * SUM(dr.r_d8_30) / NULLIF(COUNT(u.user_id), 0), 2) AS d8_30_retention_pct
FROM users u
JOIN device_ret dr
    ON u.user_id = dr.user_id
GROUP BY u.primary_device
ORDER BY d8_30_retention_pct DESC;

-- 6. Aha 모먼트 검증: 첫날 '장바구니 담기(add_to_cart)' 경험 여부에 따른 리텐션
WITH day0_cart AS (
    SELECT
        u.user_id,
        u.signup_date,
        MAX(CASE WHEN e.event_name = 'add_to_cart' AND e.event_date = u.signup_date THEN 1 ELSE 0 END) AS did_cart_day0
    FROM users u
    LEFT JOIN user_events e
        ON u.user_id = e.user_id
    GROUP BY u.user_id, u.signup_date
),
later_visit AS (
    SELECT DISTINCT d.user_id
    FROM day0_cart d
    JOIN user_events e
        ON d.user_id = e.user_id
    WHERE e.event_name <> 'signup'
      AND DATEDIFF(e.event_date, d.signup_date) BETWEEN 1 AND 30
)
SELECT
    CASE
        WHEN d.did_cart_day0 = 1 THEN 'Day0_Added_To_Cart'
        ELSE 'Day0_No_Cart'
    END AS onboarding_segment,
    COUNT(d.user_id) AS segment_users,
    COUNT(lv.user_id) AS retained_users,
    ROUND(100.0 * COUNT(lv.user_id) / NULLIF(COUNT(d.user_id), 0), 2) AS d1_30_retention_pct
FROM day0_cart d
LEFT JOIN later_visit lv
    ON d.user_id = lv.user_id
GROUP BY
    CASE
        WHEN d.did_cart_day0 = 1 THEN 'Day0_Added_To_Cart'
        ELSE 'Day0_No_Cart'
    END;
-- 7. 구매(재구매) 리텐션: 첫 구매 후 30일 내 재구매율
WITH ordered_purchases AS (
    SELECT
        user_id,
        order_date,
        ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY order_date, order_id) AS order_seq
    FROM orders
    WHERE order_status = 'COMPLETED'
),
first_second AS (
    SELECT
        f.user_id,
        STR_TO_DATE(DATE_FORMAT(f.order_date, '%Y-%m-01'), '%Y-%m-%d') AS first_purchase_month,
        f.order_date AS first_order_date,
        MIN(s.order_date) AS second_order_date
    FROM ordered_purchases f
    LEFT JOIN ordered_purchases s
        ON f.user_id = s.user_id
       AND s.order_seq >= 2
       AND s.order_date > f.order_date
    WHERE f.order_seq = 1
    GROUP BY
        f.user_id,
        STR_TO_DATE(DATE_FORMAT(f.order_date, '%Y-%m-01'), '%Y-%m-%d'),
        f.order_date
)
SELECT
    first_purchase_month,
    COUNT(user_id) AS first_time_buyers,
    COUNT(CASE WHEN DATEDIFF(second_order_date, first_order_date) BETWEEN 1 AND 30 THEN user_id END) AS repeat_within_30d,
    ROUND(
        100.0 * COUNT(CASE WHEN DATEDIFF(second_order_date, first_order_date) BETWEEN 1 AND 30 THEN user_id END)
        / NULLIF(COUNT(user_id), 0),
        2
    ) AS repeat_30d_retention_pct
FROM first_second
GROUP BY first_purchase_month
ORDER BY first_purchase_month;

-- 8. 사용자별 재방문 주기(간격) 및 활성 일수 분포
with user_date as( 
select distinct
	user_id,
    event_date
--     row_number() over (partition by user_id) as row_num_rn
from user_events
),

gaps as (
select
	user_id,
    event_date,
    datediff(
    event_date,
    lag(event_date) over(
    partition by user_id order by event_date
    )) as prev_date
from user_date
),

user_summary as (
select 
	user_id,
	count(*) as active_days,
    avg(prev_date) as avg_gap
from gaps
group by user_id
)

select
	active_days,
    count(user_id) as user_count,
    round(avg(avg_gap),2) as avg_revisit_days
from user_summary
group by active_days
order by active_days; 
-- 9. 사용자 생애주기 상태 분류 (Active / Churned / Never Activated)
WITH last_act AS (
    SELECT
        u.user_id,
        MAX(CASE WHEN e.event_name <> 'signup' THEN e.event_date END) AS last_active_date
    FROM users u
    LEFT JOIN user_events e
        ON u.user_id = e.user_id
    GROUP BY u.user_id
),
status_classified AS (
    SELECT
        user_id,
        CASE
            WHEN last_active_date IS NULL THEN '3_Never_Activated'
            WHEN last_active_date >= '2026-11-01' THEN '1_Active_Recent_15d'
            ELSE '2_Churned_Before_Nov'
        END AS user_lifecycle_status
    FROM last_act
)
SELECT
    user_lifecycle_status,
    COUNT(user_id) AS users,
    ROUND(100.0 * COUNT(user_id) / SUM(COUNT(user_id)) OVER (), 2) AS share_pct
FROM status_classified
GROUP BY user_lifecycle_status
ORDER BY user_lifecycle_status;

-- 10. Cohort 누적 ARPU(0일차, 7일 이내, 30일 이내) 추이
WITH cohort_orders AS (
    SELECT
        u.user_id,
        STR_TO_DATE(DATE_FORMAT(u.signup_date, '%Y-%m-01'), '%Y-%m-%d') AS cohort_month,
        DATEDIFF(o.order_date, u.signup_date) AS days_since_signup,
        o.total_amount
    FROM users u
    LEFT JOIN orders o
        ON u.user_id = o.user_id
       AND o.order_status = 'COMPLETED'
),
cohort_size AS (
    SELECT
        STR_TO_DATE(DATE_FORMAT(signup_date, '%Y-%m-01'), '%Y-%m-%d') AS cohort_month,
        COUNT(user_id) AS users
    FROM users
    GROUP BY STR_TO_DATE(DATE_FORMAT(signup_date, '%Y-%m-01'), '%Y-%m-%d')
)
SELECT
    cs.cohort_month,
    cs.users AS cohort_users,
    ROUND(COALESCE(SUM(CASE WHEN co.days_since_signup = 0 THEN co.total_amount END), 0) / NULLIF(cs.users, 0), 2) AS d0_cum_arpu,
    ROUND(COALESCE(SUM(CASE WHEN co.days_since_signup BETWEEN 0 AND 7 THEN co.total_amount END), 0) / NULLIF(cs.users, 0), 2) AS d7_cum_arpu,
    ROUND(COALESCE(SUM(CASE WHEN co.days_since_signup BETWEEN 0 AND 30 THEN co.total_amount END), 0) / NULLIF(cs.users, 0), 2) AS d30_cum_arpu
FROM cohort_size cs
LEFT JOIN cohort_orders co
    ON cs.cohort_month = co.cohort_month
GROUP BY cs.cohort_month, cs.users
ORDER BY cs.cohort_month;
