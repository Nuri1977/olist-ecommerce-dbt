-- Lesson 16: Incremental Core Mart Fact Table — fct_orders
-- Official docs (v1.12): https://docs.getdbt.com/docs/build/incremental-models
-- Initial build (--full-refresh): loads all historical orders (92,909 pre-Aug 2018 rows).
-- Subsequent runs: is_incremental() filters ONLY newly arrived orders (e.g. +6,532 Aug 2018 batch)!

{{
    config(
        materialized='incremental',
        unique_key='order_id',
        on_schema_change='append_new_columns'
    )
}}

with orders as (
    select * from {{ ref('stg_orders') }}
    {% if is_incremental() %}
    -- Process only orders newer than the latest timestamp already persisted in {{ this }}
    where order_purchased_at > (
        select coalesce(max(order_purchased_at), timestamp '1900-01-01')
        from {{ this }}
    )
    {% endif %}
),

items as (
    select
        order_id,
        count(*) as item_count,
        sum(item_price_brl) as items_subtotal_brl,
        sum(freight_value_brl) as freight_total_brl
    from {{ ref('stg_order_items') }}
    group by 1
),

payments as (
    select * from {{ ref('int_order_payments_pivoted') }}
),

reviews as (
    select * from {{ ref('int_order_reviews_agg') }}
),

customers as (
    select * from {{ ref('stg_customers') }}
),

regions as (
    select
        state_code,
        region_name
    from {{ ref('br_state_regions') }}
)

select
    o.order_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    coalesce(rg.region_name, 'Unknown') as customer_region,
    o.order_status,
    o.order_purchased_at,
    o.order_approved_at,
    o.delivered_to_customer_at,
    o.estimated_delivery_at,
    o.is_late_delivery,
    o.delivery_sla_bucket,
    coalesce(i.item_count, 0) as item_count,
    coalesce(i.items_subtotal_brl, 0) as items_subtotal_brl,
    coalesce(i.freight_total_brl, 0) as freight_total_brl,
    coalesce(p.total_payment_brl, 0) as total_payment_brl,
    coalesce(p.credit_card_brl, 0) as credit_card_brl,
    coalesce(p.boleto_brl, 0) as boleto_brl,
    coalesce(p.uses_voucher, false) as uses_voucher,
    r.avg_review_score
from orders o
left join customers c on o.customer_id = c.customer_id
left join regions rg on c.customer_state = rg.state_code
left join items i on o.order_id = i.order_id
left join payments p on o.order_id = p.order_id
left join reviews r on o.order_id = r.order_id
