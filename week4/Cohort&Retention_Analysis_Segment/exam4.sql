-- 4. 유입 채널별 1~30일 내 재방문 리텐션 비교
-- acquisition_channel별 가입자 수 대비 가입 후 1~30일 이내 재방문 사용자 비율(%)을 비교

with user_data as (
select distinct 
	user_id,
    signup_date,
    acquisition_channel
from users
),

retail_user as (
select
	ud.user_id,
    ud.acquisition_channel,
	datediff(ue.event_date, ud.signup_date) as diff_event_sign
from user_data ud
left join user_events ue
	on ud.user_id = ue.user_id
where signup_date is not null
and datediff(event_date, signup_date) between 1 and 30
)

select
	ud.acquisition_channel,
    count(distinct ud.user_id) as total_user,
    count(distinct ru.user_id) as retail_user,
    round(100*count(distinct ru.user_id)/ count(distinct ud.user_id), 2) AS retention_pct
from user_data ud
left join retail_user ru
	on ud.user_id = ru.user_id
group by ud.acquisition_channel
ORDER BY retention_pct DESC;
-- -----------------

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