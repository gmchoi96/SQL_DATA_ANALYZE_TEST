-- 1. 가입 월별 코호트(cohort) & Day 1 / Day 7 / Day 30 Classic Retention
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