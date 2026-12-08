-- 1. 가입 월별 코호트(cohort) & Day 1 / Day 7 / Day 30 Classic Retention
-- 가입 월(STR_TO_DATE(DATE_FORMAT(signup_date, '%Y-%m-01'), '%Y-%m-%d'))
-- 코호트별로 DATEDIFF(event_date, signup_date)가 1, 7, 30인 날 활동한 사용자 비율을 구하기
-- 코호트 : 같은 달에 가입하거나 첫 구매·설치 등 특정 기준 행동을 한 사용자 집단

with cohort as (
    SELECT
        user_id,
        signup_date,
        STR_TO_DATE(DATE_FORMAT(signup_date, '%Y-%m-01'), '%Y-%m-%d') AS cohort_month
    FROM users
),
diffdate as (
select
	c.user_id,
    c.cohort_month,
    datediff(ue.event_date,c.signup_date) as diff_date
from cohort c
left join user_events ue
	on ue.user_id = c.user_id
where DATEDIFF(ue.event_date, c.signup_date) IN (1, 7, 30)
)

select
	c.cohort_month,
    count(distinct c.user_id) as cohort_count,
    round(100*count(distinct case when d.diff_date=1 then d.user_id end)/count(distinct c.user_id), 2) as diff_1,
    round(100*count(distinct case when d.diff_date=7 then d.user_id end)/count(distinct c.user_id), 2) as diff_7,
    round(100*count(distinct case when d.diff_date=30 then d.user_id end)/count(distinct c.user_id), 2) as diff_30
from cohort c
left join diffdate d
	on c.user_id = d.user_id
group by c.cohort_month;


-- ---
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
    