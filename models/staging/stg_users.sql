-- Un registro por usuario. Se excluyen datos personales que no se usan en el
-- análisis: nombre, apellido, email, dirección, código postal y coordenadas.
select
    id as user_id,
    age,
    gender,
    country,
    state,
    city,
    traffic_source,
    created_at
from {{ source('thelook_ecommerce', 'users') }}
