-- Lesson 09 (updated Lesson 23 for public mart governance): Singular SQL Data Test
-- Returns rows where an order's total payment is <= 0 BRL.
-- Real Olist data contains rare R$ 0.00 voucher/canceled edge cases -> severity: warn!
{{ config(severity = 'warn') }}

select
    order_id,
    total_payment_brl,
    order_status
from {{ ref('fct_orders') }}
where total_payment_brl <= 0
