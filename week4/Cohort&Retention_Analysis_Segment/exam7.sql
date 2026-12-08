-- 7. 구매(재구매) 리텐션: 첫 구매 후 30일 내 재구매율
-- 완료 주문(COMPLETED) 기준으로 첫 구매 월 코호트별 첫 구매자 수와
-- 첫 구매 후 1~30일 이내 2번째 완료 주문을 한 재구매 리텐션율(%)을 구하기

WITH ordered_purchases AS (
    SELECT
        user_id,
        order_date,
        ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY order_date, order_id) AS order_seq
    FROM orders
    WHERE order_status = 'COMPLETED'
),
first_second AS (
    SELECT
        f.user_id,
        STR_TO_DATE(DATE_FORMAT(f.order_date, '%Y-%m-01'), '%Y-%m-%d') AS first_purchase_month,
        f.order_date AS first_order_date,
        MIN(s.order_date) AS second_order_date
    FROM ordered_purchases f
    LEFT JOIN ordered_purchases s
        ON f.user_id = s.user_id
       AND s.order_seq >= 2
       AND s.order_date > f.order_date
    WHERE f.order_seq = 1
    GROUP BY
        f.user_id,
        STR_TO_DATE(DATE_FORMAT(f.order_date, '%Y-%m-01'), '%Y-%m-%d'),
        f.order_date
)
SELECT
    first_purchase_month,
    COUNT(user_id) AS first_time_buyers,
    COUNT(CASE WHEN DATEDIFF(second_order_date, first_order_date) BETWEEN 1 AND 30 THEN user_id END) AS repeat_within_30d,
    ROUND(
        100.0 * COUNT(CASE WHEN DATEDIFF(second_order_date, first_order_date) BETWEEN 1 AND 30 THEN user_id END)
        / NULLIF(COUNT(user_id), 0),
        2
    ) AS repeat_30d_retention_pct
FROM first_second
GROUP BY first_purchase_month
ORDER BY first_purchase_month;