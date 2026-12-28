-- Lesson 09: Singular SQL Data Test
-- Returns rows where an order was somehow delivered BEFORE it was purchased!
-- Zero rows returned = PASS!

select
    order_id,
    order_purchased_at,
    delivered_to_customer_at
from {{ ref('stg_orders') }}
where delivered_to_customer_at is not null
  and delivered_to_customer_at < order_purchased_at
