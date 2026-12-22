-- Un registro por pedido. Se omite gender: es una copia de users.gender.
select
    order_id,
    user_id,
    status as order_status,
    num_of_item as num_items,
    created_at,
    shipped_at,
    delivered_at,
    returned_at
from {{ source('thelook_ecommerce', 'orders') }}
