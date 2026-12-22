-- Un registro por línea de pedido, con atributos de producto y usuario.
-- Ingresos netos (CLAUDE.md): sale_price sin los estados Cancelled ni Returned.

with order_items as (
    select * from {{ ref('stg_order_items') }}
),

products as (
    select product_id, category, department, brand, cost
    from {{ ref('stg_products') }}
),

users as (
    select user_id, country, traffic_source
    from {{ ref('stg_users') }}
),

joined as (
    select
        order_items.order_item_id,
        order_items.order_id,
        order_items.user_id,
        order_items.product_id,
        order_items.inventory_item_id,
        order_items.order_item_status,
        order_items.created_at,
        order_items.shipped_at,
        order_items.delivered_at,
        order_items.returned_at,
        products.category,
        products.department,
        products.brand,
        users.country,
        users.traffic_source,
        order_items.sale_price,
        products.cost,
        order_items.order_item_status not in ('Cancelled', 'Returned') as is_net_revenue
    from order_items
    left join products on order_items.product_id = products.product_id
    left join users on order_items.user_id = users.user_id
)

select
    *,
    case when is_net_revenue then sale_price else 0 end as net_revenue,
    case when is_net_revenue then sale_price - cost else 0 end as gross_margin
from joined
