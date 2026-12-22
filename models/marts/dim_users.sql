-- Un registro por usuario, con métricas de compra desde fct_order_items.
-- Un pedido cuenta como compra si tiene al menos una línea no cancelada
-- (definición de comprador activo en CLAUDE.md).

with users as (
    select * from {{ ref('stg_users') }}
),

order_items as (
    select * from {{ ref('fct_order_items') }}
),

user_orders as (
    select
        user_id,
        min(case when order_item_status != 'Cancelled' then created_at end) as first_order_at,
        count(distinct case when order_item_status != 'Cancelled' then order_id end) as total_orders,
        sum(net_revenue) as lifetime_net_revenue
    from order_items
    group by user_id
)

select
    users.user_id,
    users.age,
    users.gender,
    users.country,
    users.state,
    users.city,
    users.traffic_source,
    users.created_at,
    user_orders.first_order_at,
    coalesce(user_orders.total_orders, 0) as total_orders,
    coalesce(user_orders.lifetime_net_revenue, 0) as lifetime_net_revenue
from users
left join user_orders on users.user_id = user_orders.user_id
