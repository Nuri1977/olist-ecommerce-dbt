-- Lesson 15: Core Mart Fact Table — fct_order_items (Materialized as TABLE)
-- Composite grain: (order_id, order_item_id) — 112,650 Olist line items with English categories & SLA buckets.

with items as (
    select * from {{ ref('stg_order_items') }}
),

orders as (
    select
        order_id,
        customer_id,
        order_status,
        order_purchased_at,
        is_late_delivery,
        delivery_sla_bucket
    from {{ ref('stg_orders') }}
),

products as (
    select
        product_id,
        product_category_en
    from {{ ref('dim_products') }}
)

select
    i.order_id,
    i.order_item_id,
    i.product_id,
    i.seller_id,
    o.customer_id,
    o.order_status,
    o.order_purchased_at,
    o.is_late_delivery,
    o.delivery_sla_bucket,
    coalesce(p.product_category_en, 'uncategorized') as product_category_en,
    i.item_price_brl,
    i.freight_value_brl,
    i.total_item_amount_brl
from items i
inner join orders o on i.order_id = o.order_id
left join products p on i.product_id = p.product_id
