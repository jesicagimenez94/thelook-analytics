-- Un registro por unidad vendida. sale_price es la base de los ingresos.
select
    id as order_item_id,
    order_id,
    user_id,
    product_id,
    inventory_item_id,
    status as order_item_status,
    sale_price,
    created_at,
    shipped_at,
    delivered_at,
    returned_at
from {{ source('thelook_ecommerce', 'order_items') }}
