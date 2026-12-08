-- 6. Aha 모먼트 검증: 첫날 '장바구니 담기(add_to_cart)' 경험 여부에 따른 리텐션
-- 가입 당일(event_date = signup_date)에
-- add_to_cart를 한 그룹과 하지 않은 그룹의 1~30일 내 재방문율(%) 차이를 비교

with retention_user as(
select distinct
	u.user_id,
    u.signup_date,
    max(case when ue.event_name = 'add_to_cart'
    and ue.event_date = u.signup_date THEN 1 ELSE 0
    end) as did_cart_day0
from users u
left join user_events ue
	on u.user_id = ue.user_id
group by u.user_id, u.signup_date
)

select
	case when did_cart_day0=1 then "add_at_signup" else "add_at_other" end as add2cart_at_signup,
	count(distinct r.user_id) count_users,
    count(distinct case when datediff(ue.event_date, r.signup_date)
    between 1 and 30 then r.user_id end) as d1to30_revisit,
   round(100* count(distinct case when datediff(ue.event_date, r.signup_date)
    between 1 and 30 then r.user_id end)
    /nullif(count(distinct r.user_id),0),2)as revisit_pct
from retention_user r
left join user_events ue
	on r.user_id = ue.user_id
group by r.did_cart_day0;

-- ---------------------------------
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
