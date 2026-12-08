-- 3. 주간 코호트(Weekly Cohort) Retention 매트릭스 (Week 0 ~ Week 4)
-- 가입 주(DATE_SUB(signup_date, INTERVAL WEEKDAY(signup_date) DAY))
-- 코호트별로 Week 0부터 Week 4까지의 리텐션율(%)을 피벗 형태로 출력
-- with cohort_week as (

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


