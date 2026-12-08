-- 10. Cohort 누적 ARPU(0일차, 7일 이내, 30일 이내) 추이
-- 가입 월별 코호트가 가입 후 0일차(당일), 0~7일, 0~30일 동안 만든 완료 주문(COMPLETED) 기준 
-- 1인당 누적 매출(ARPU)을 구하고, 저조한 코호트 개선 가설 3가지를 정리

with test as (
select
	user_id,
    signup_date,
    str_to_date(date_format(signup_date, '%Y-%m-%01'), '%Y-%m-%d') as signup_month
from users
),

test2 as (
select 
	u.user_id,
    o.order_date,
    o.total_amount,
    signup_month,
    order_status,
    datediff(o.order_date, u.signup_date) as date_diff
from test u
left join orders o
	on u.user_id = o.user_id
-- where order_status = 'completed'
)

select
signup_month,
count(distinct user_id) as cohort_user,
round(sum(case when order_status = 'completed' and date_diff = '0' then total_amount end)/nullif(count(distinct user_id),0),2) as d0_amount,
round(sum(case when order_status = 'completed' and date_diff between 0 and 7 then total_amount end)/nullif(count(distinct user_id),0),2) as d7_amount,
round(sum(case when order_status = 'completed' and date_diff between 0 and 30 then total_amount end)/nullif(count(distinct user_id),0),2) as d30_amount
from test2
group by signup_month;

-- ------------------------------------------------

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
