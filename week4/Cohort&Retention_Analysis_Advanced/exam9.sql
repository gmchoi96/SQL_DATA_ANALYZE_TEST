-- 9. 사용자 생애주기 상태 분류 (Active / Churned / Never Activated)
-- 2026-11-15 기준으로 전체 가입자를 1_Active_Recent_15d(마지막 활동일 >= '2026-11-01'),
-- 2_Churned_Before_Nov(마지막 활동일 < '2026-11-01'), 3_Never_Activated(활동 이력 없음)로
-- 3_Never_Activated(활동 이력 없음)로 나누어 인원과 비중(%)을 구하세요.

with test as (
select
	u.user_id,
    max(ue.event_date) as recent_event_date
from users u
left join user_events ue
	on u.user_id = ue.user_id
group by u.user_id
)
select
	case when recent_event_date>='2026-11-01' then '1.active_user'
    when recent_event_date<'2026-11-01' then '2.churned_user'
    when recent_event_date is null then '3.never_active_user' end as user_type,
    count(user_id) as user_count,
    round(100*count(user_id)/nullif(sum(count(user_id)) over(),0),2) as pct_active
from test
group by user_type
order by user_type;

-- -------------------------------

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