with orders as (
    select * from {{ ref('stg_orders') }}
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
    select
        order_id,
        avg(review_score) as avg_review_score,
        count(*) as review_count
    from {{ ref('stg_order_reviews') }}
    group by 1
),

customers as (
    select * from {{ ref('stg_customers') }}
)

select
    o.order_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    o.order_status,
    o.order_purchased_at,
    o.order_approved_at,
    o.delivered_to_customer_at,
    o.estimated_delivery_at,
    case
        when o.delivered_to_customer_at is not null
         and o.estimated_delivery_at is not null
         and o.delivered_to_customer_at > o.estimated_delivery_at
        then true
        else false
    end as is_late_delivery,
    coalesce(i.item_count, 0) as item_count,
    coalesce(i.items_subtotal_brl, 0) as items_subtotal_brl,
    coalesce(i.freight_total_brl, 0) as freight_total_brl,
    coalesce(p.total_payment_brl, 0) as total_payment_brl,
    coalesce(p.credit_card_brl, 0) as credit_card_brl,
    coalesce(p.boleto_brl, 0) as boleto_brl,
    r.avg_review_score
from orders o
left join customers c on o.customer_id = c.customer_id
left join items i on o.order_id = i.order_id
left join payments p on o.order_id = p.order_id
left join reviews r on o.order_id = r.order_id
