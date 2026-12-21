# Fuente de datos: `bigquery-public-data.thelook_ecommerce`

TheLook es un e-commerce de ropa **ficticio**: Google genera los datos por programa y los publica como dataset público de BigQuery. Lo consultamos en modo lectura desde el proyecto `portfolio-thelook-518416`, que está en el sandbox de BigQuery: no tiene facturación y no paga nada. No guardamos nada en el dataset público.

Relevado el 2026-12-21 con `bq ls` y `bq show`.

> **Ojo: los datos cambian.** Todas las tablas tenían `lastModifiedTime` = 2026-12-21 02:49 UTC, así que el dataset se regenera de forma periódica. Los conteos de abajo son de esa fecha. Si un análisis tiene que poder reproducirse, conviene fijar una fecha de corte (por ejemplo, filtrar por `created_at`).

## Tablas

Ninguna tabla está particionada ni clusterizada, así que cualquier consulta lee la tabla entera (las columnas que se seleccionen). La más pesada es `events` (~384 MB).

| Tabla | Filas | Tamaño | Qué representa | Grano |
|---|---:|---:|---|---|
| `distribution_centers` | 10 | <1 KB | Centros de distribución | 1 fila por centro |
| `products` | 29.120 | 4,3 MB | Catálogo de productos | 1 fila por producto |
| `users` | 100.000 | 19,8 MB | Clientes registrados | 1 fila por usuario |
| `orders` | 124.617 | 6,7 MB | Pedidos (cabecera) | 1 fila por pedido |
| `order_items` | 180.478 | 13,5 MB | Líneas de pedido | 1 fila por unidad vendida |
| `inventory_items` | 486.599 | 80,7 MB | Unidades físicas en stock | 1 fila por unidad de inventario |
| `events` | 2.419.162 | 384,1 MB | Eventos web (navegación) | 1 fila por evento |

## Columnas principales

### `distribution_centers`
| Columna | Tipo | Nota |
|---|---|---|
| `id` | INTEGER | PK |
| `name` | STRING | Nombre del centro (ciudad) |
| `latitude`, `longitude` | FLOAT | Ubicación |
| `distribution_center_geom` | GEOGRAPHY | Punto geográfico |

### `products`
| Columna | Tipo | Nota |
|---|---|---|
| `id` | INTEGER | PK |
| `name`, `brand`, `category`, `department` | STRING | Descripción y jerarquía del producto |
| `sku` | STRING | Código del producto |
| `cost` | FLOAT | Costo unitario |
| `retail_price` | FLOAT | Precio de lista |
| `distribution_center_id` | INTEGER | FK → `distribution_centers.id` |

### `users`
| Columna | Tipo | Nota |
|---|---|---|
| `id` | INTEGER | PK |
| `first_name`, `last_name`, `email` | STRING | Datos personales (ficticios) |
| `age` | INTEGER | Edad |
| `gender` | STRING | Género |
| `country`, `state`, `city`, `postal_code`, `street_address` | STRING | Dirección |
| `latitude`, `longitude`, `user_geom` | FLOAT / GEOGRAPHY | Ubicación |
| `traffic_source` | STRING | Canal de adquisición del usuario |
| `created_at` | TIMESTAMP | Fecha de alta |

### `orders`
| Columna | Tipo | Nota |
|---|---|---|
| `order_id` | INTEGER | PK (se llama `order_id`, no `id`) |
| `user_id` | INTEGER | FK → `users.id` |
| `status` | STRING | Estado del pedido |
| `gender` | STRING | Género del comprador (copiado de `users`) |
| `created_at`, `shipped_at`, `delivered_at`, `returned_at` | TIMESTAMP | Hitos del ciclo de vida |
| `num_of_item` | INTEGER | Cantidad de ítems del pedido |

`orders` no tiene montos: la facturación se calcula sumando `order_items.sale_price`.

### `order_items`
| Columna | Tipo | Nota |
|---|---|---|
| `id` | INTEGER | PK |
| `order_id` | INTEGER | FK → `orders.order_id` |
| `user_id` | INTEGER | FK → `users.id` (repite el de `orders`) |
| `product_id` | INTEGER | FK → `products.id` |
| `inventory_item_id` | INTEGER | FK → `inventory_items.id` |
| `status` | STRING | Estado de la línea |
| `created_at`, `shipped_at`, `delivered_at`, `returned_at` | TIMESTAMP | Hitos de la línea |
| `sale_price` | FLOAT | Precio de venta: es la base de las métricas de ingresos |

### `inventory_items`
| Columna | Tipo | Nota |
|---|---|---|
| `id` | INTEGER | PK |
| `product_id` | INTEGER | FK → `products.id` |
| `created_at` | TIMESTAMP | Ingreso al stock |
| `sold_at` | TIMESTAMP | Venta (si es NULL, sigue en stock) |
| `cost` | FLOAT | Costo de la unidad |
| `product_category`, `product_name`, `product_brand`, `product_department`, `product_sku`, `product_retail_price` | STRING / FLOAT | Copia de los atributos de `products` |
| `product_distribution_center_id` | INTEGER | FK → `distribution_centers.id` |

### `events`
| Columna | Tipo | Nota |
|---|---|---|
| `id` | INTEGER | PK |
| `user_id` | INTEGER | FK → `users.id` |
| `session_id` | STRING | Sesión de navegación |
| `sequence_number` | INTEGER | Orden del evento dentro de la sesión |
| `created_at` | TIMESTAMP | Momento del evento |
| `event_type` | STRING | Tipo de evento |
| `uri` | STRING | Página visitada |
| `traffic_source` | STRING | Canal de la sesión |
| `browser` | STRING | Navegador |
| `ip_address`, `city`, `state`, `postal_code` | STRING | Origen del tráfico |

## Relaciones

BigQuery no declara claves primarias ni foráneas en este dataset. Las relaciones de abajo salen de los nombres de las columnas y no se comprobaron con consultas.

```mermaid
erDiagram
    users ||--o{ orders : "users.id = orders.user_id"
    users ||--o{ events : "users.id = events.user_id"
    orders ||--|{ order_items : "orders.order_id = order_items.order_id"
    products ||--o{ order_items : "products.id = order_items.product_id"
    inventory_items ||--o| order_items : "inventory_items.id = order_items.inventory_item_id"
    products ||--o{ inventory_items : "products.id = inventory_items.product_id"
    distribution_centers ||--o{ products : "distribution_centers.id = products.distribution_center_id"
    distribution_centers ||--o{ inventory_items : "id = product_distribution_center_id"
```

En palabras:

- **Ventas:** `users` → `orders` → `order_items` → `products`. La tabla central para analizar ventas es `order_items`. Ya trae `user_id` y `product_id`, así que muchas consultas no necesitan pasar por `orders`.
- **Inventario:** cada `order_items` apunta a la unidad física vendida (`inventory_item_id`). `inventory_items` tiene el costo real de esa unidad, que permite calcular margen (`sale_price - cost`).
- **Logística:** los productos y las unidades de inventario se asignan a un `distribution_centers`.
- **Comportamiento web:** `events` se une a `users` por `user_id`. No tiene `order_id`, así que para vincular sesiones con compras hay que cruzar por usuario y fecha.

## Puntos a tener en cuenta

- **Datos repetidos entre tablas:** `inventory_items` copia los atributos de `products`, `orders.gender` copia `users.gender` y `order_items.user_id` repite `orders.user_id`. Antes de usar una copia, conviene verificar que coincida con la tabla original.
- **El estado está en dos niveles:** `orders.status` y `order_items.status`. Hay que definir cuál se usa para cada métrica (por ejemplo, si se excluyen cancelaciones y devoluciones).
- **Columnas sin verificar:** no se revisaron los valores de `status`, `event_type` ni `traffic_source`, ni cuántos nulos tiene cada columna. Eso queda para el perfilado de datos.
- **Costo:** como no hay particiones, conviene seleccionar solo las columnas necesarias, sobre todo en `events`.
