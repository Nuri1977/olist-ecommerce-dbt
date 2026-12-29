-- Lesson 19: Core Mart Fact Table — fct_order_items (with dbt_utils surrogate key + var() filter)
-- Composite grain: (order_id, order_item_id) hashed into deterministic order_item_sk!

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
    where order_purchased_at >= timestamp '{{ var("min_order_date") }}'
),

products as (
    select
        product_id,
        product_category_en
    from {{ ref('dim_products') }}
)

select
    {{ dbt_utils.generate_surrogate_key(['i.order_id', 'i.order_item_id']) }} as order_item_sk,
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
