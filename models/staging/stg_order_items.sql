-- Lesson 06: Staging SQL Model for Olist Order Items (1-to-1 with raw.olist_order_items_dataset)
-- Composite grain: (order_id, order_item_id) — 112,650 line items.
-- Materialized as a VIEW in the staging schema (inherited from dbt_project.yml).

with source as (
    select * from {{ source('olist_raw', 'olist_order_items_dataset') }}
),

cleaned as (
    select
        order_id,
        cast(order_item_id as integer) as order_item_id,
        product_id,
        seller_id,
        cast(shipping_limit_date as timestamp) as shipping_limit_at,
        {{ brl_amount('price') }} as item_price_brl,
        {{ brl_amount('freight_value') }} as freight_value_brl,
        {{ brl_amount('price') }} + {{ brl_amount('freight_value') }} as total_item_amount_brl
    from source
)

select * from cleaned
