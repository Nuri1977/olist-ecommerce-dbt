-- Lesson 17: Incremental Strategy — delete+insert (Ops Rollup Mart)
-- Official docs (v1.12): https://docs.getdbt.com/docs/build/incremental-strategy
-- Replaces touched (order_date, product_category_en) slices cleanly with zero duplicates!

{{
    config(
        materialized='incremental',
        incremental_strategy='merge' if target.type == 'databricks' else 'delete+insert',
        unique_key='daily_category_key',
        on_schema_change='append_new_columns'
    )
}}

with items as (
    select
        cast(order_purchased_at as date) as order_date,
        product_category_en,
        order_id,
        item_price_brl,
        freight_value_brl,
        total_item_amount_brl
    from {{ ref('fct_order_items') }}
    {% if is_incremental() %}
    where cast(order_purchased_at as date) >= (
        select {{ dbt.dateadd('day', -3, "coalesce(max(order_date), date '1900-01-01')") }}
        from {{ this }}
    )
    {% endif %}
)

select
    cast(order_date as string) || '|' || product_category_en as daily_category_key,
    order_date,
    product_category_en,
    count(distinct order_id) as order_count,
    count(*) as items_sold,
    sum(item_price_brl) as items_gmv_brl,
    sum(freight_value_brl) as freight_brl,
    sum(total_item_amount_brl) as gross_sales_brl
from items
group by 1, 2, 3
