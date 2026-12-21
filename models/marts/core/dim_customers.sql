with orders as (
    select * from {{ ref('fct_orders') }}
)

select
    customer_unique_id,
    min(customer_city) as primary_city,
    min(customer_state) as primary_state,
    count(distinct order_id) as total_orders,
    min(order_purchased_at) as first_order_at,
    max(order_purchased_at) as last_order_at,
    sum(total_payment_brl) as lifetime_spend_brl,
    avg(avg_review_score) as avg_customer_review_score
from orders
where customer_unique_id is not null
group by 1
