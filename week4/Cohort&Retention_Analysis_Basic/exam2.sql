-- 2. Bracket(구간) Retention: D1~7, D8~14, D15~30 재방문율
-- 가입 월별 코호트의 1~7일, 8~14일, 15~30일 구간 내 재방문율(%)을 구하기

with user_data as (
	select
		u.user_id,
		str_to_date(date_format(u.signup_date, '%Y-%m-01'), '%Y-%m-%d') as cohort_month,
		u.signup_date,
		ue.event_date
	from users u
	left join user_events ue
		on u.user_id = ue.user_id
	-- group by u.user_id, ue.event_date
),

diff_month as (
select distinct
	cohort_month,
	user_id,
    case
		when datediff(event_date, signup_date) between 1 and 7 then 's1'
        when datediff(event_date, signup_date) between 8 and 14 then 's2'
        when datediff(event_date, signup_date) between 15 and 30 then 's3'
        end as diff_month
from user_data
where event_date is not null
-- and event_name <> 'signup'
and datediff(event_date, signup_date) between 1 and 30
)

select
	u.cohort_month,
	count(distinct u.user_id),
    100*(count(distinct case when diff_month='s1' then d.user_id end)/count(distinct u.user_id)) as fir_week,
    100*(count(distinct case when diff_month='s2' then d.user_id end)/count(distinct u.user_id)) as sec_week,
    100*(count(distinct case when diff_month='s3' then d.user_id end)/count(distinct u.user_id)) as thir_week
from user_data u
left join diff_month d
	on u.user_id = d.user_id
and u.cohort_month = d.cohort_month
group by u.cohort_month;
-- -------------------------------------------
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