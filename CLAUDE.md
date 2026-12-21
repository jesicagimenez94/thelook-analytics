# thelook-analytics

## Contexto
- Proyecto GCP: portfolio-thelook-518416, en modo sandbox de BigQuery (sin facturación).
- Fuente: bigquery-public-data.thelook_ecommerce (región US). Ver docs/fuente.md.
- dbt con tres targets: dev (dataset thelook_dev, por defecto), ci (thelook_ci) y prod (thelook_prod).
- dbt está instalado en el entorno virtual del repo: correlo como .venv/Scripts/dbt (por ejemplo, .venv/Scripts/dbt build).

## Reglas
- Trabajá siempre en dev. Nunca corras --target prod: producción la despliega GitHub Actions.
- Cada cambio va en una rama nueva; al terminar, corré dbt build en dev y abrí un pull request.
- Antes de una consulta pesada, hacé bq query --dry_run y decime los bytes a escanear.
- Todo modelo nuevo lleva descripción y tests en su schema.yml.

## Límites del sandbox
- Las tablas vencen a los 60 días: no guardes nada que no se pueda reconstruir con dbt.
- 10 GiB de almacenamiento en total: staging como vistas, solo los marts como tablas.
- Sin DML: no uses modelos incrementales ni snapshots de dbt.

## Definiciones de negocio
- Ingresos netos = sale_price de order_items, sin estados Cancelled ni Returned.
- Comprador activo = usuario con al menos un pedido no cancelado en el período.
