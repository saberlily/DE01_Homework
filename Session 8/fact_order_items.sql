with ranked as (
    select
        *,
        {{ latest_rank() }} as rn
    from {{ source('stylehub_bronze', 'order_items') }}
),

items as (
    select
        id as order_item_id,
        order_id,
        product_id,
        sale_price,
        quantity,
        amount
    from ranked
    where rn = 1
),

orders_ranked as (
    select
        *,
        row_number() over (
            partition by order_id
            order by updated_at desc, ingested_at desc
        ) as rn
    from {{ ref('fact_orders') }}
),

latest_orders as (
    select * from orders_ranked
    where rn = 1
),

products as (
    select
        cast(product_id as string) as product_id,
        cost,
        if(row_number() over (partition by product_id order by valid_from) = 1,
           date '1900-01-01', date(valid_from)) as valid_from,
        coalesce(date(valid_to), date '9999-12-31') as valid_to
    from {{ ref('dim_products_type2') }}
)

select
    i.order_item_id,
    i.order_id,
    i.product_id,
    o.user_id,
    o.order_status,
    o.order_date,
    i.sale_price,
    i.quantity,
    i.amount,
    p.cost * i.quantity as total_cost
from items as i
join latest_orders as o
    on i.order_id = o.order_id
left join products as p
    on cast(i.product_id as string) = p.product_id
    and date(o.order_date) >= p.valid_from
    and date(o.order_date) < p.valid_to