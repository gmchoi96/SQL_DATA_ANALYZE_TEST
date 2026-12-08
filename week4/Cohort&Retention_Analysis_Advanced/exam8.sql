-- 8. 사용자별 재방문 주기(간격) 및 활성 일수 분포
-- LAG()로 방문일 간 간격(DATEDIFF)을 구한 뒤,
-- 활성 일수(active_days)별 사용자 수와 평균 재방문 간격(일) 집계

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
