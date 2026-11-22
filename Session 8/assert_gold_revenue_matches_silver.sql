-- Singular test: tổng revenue ở Gold phải khớp với amount tính lại từ Silver theo từng tháng.
-- Mỗi dòng trả về là một tháng mà hai con số lệch nhau.

with gold as (
    select
        order_month,
        sum(revenue) as gold_revenue
    from {{ ref('revenue_by_month_category') }}
    group by order_month
),

silver as (
    select
        date_trunc(date(o.order_date), month) as order_month,
        sum(i.amount) as silver_revenue
    from {{ ref('fact_order_items') }} as i
    join {{ ref('fact_orders') }} as o
        on i.order_id = o.order_id
    where o.order_status not in ('Cancelled', 'Returned')
    group by order_month
)

select
    coalesce(g.order_month, s.order_month) as order_month,
    g.gold_revenue,
    s.silver_revenue,
    coalesce(g.gold_revenue, 0) - coalesce(s.silver_revenue, 0) as diff
from gold as g
full outer join silver as s
    on g.order_month = s.order_month
where abs(coalesce(g.gold_revenue, 0) - coalesce(s.silver_revenue, 0)) > 0.01
order by order_month