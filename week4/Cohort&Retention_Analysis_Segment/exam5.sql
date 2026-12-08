--  5. 주 사용 디바이스(primary_device)별 리텐션 차이 분석
-- primary_device별로 1~7일 재방문율과 8~30일 재방문율을 각각 구해 비교

with singup_user as (
	select
		u.user_id,
		u.signup_date,
        ue.event_date,
		u.primary_device
	from users u
	left join user_events ue
		on u.user_id = ue.user_id
	where signup_date is not null
),


retention_user as (
select
	user_id,
	datediff(event_date, signup_date) as ss
from singup_user
where event_date is not null and datediff(event_date, signup_date) between 1 and 30
)

select
	su.primary_device,
	count(distinct su.user_id) as count_user,
	100*count(distinct case when ss<=7 then ru.user_id end)/count(distinct su.user_id) as d1to7_retention,
    100*count(distinct case when ss between 8 and 30 then ru.user_id end)/count(distinct su.user_id) as d8to30_retention
from singup_user su
left join retention_user ru
	on su.user_id = ru.user_id
group by su.primary_device
ORDER BY d8to30_retention DESC;

-- --------------------------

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