-- Lesson 09: Singular SQL Data Test
-- Returns rows where an order's total payment is <= 0 BRL.
-- Real Olist data contains rare R$ 0.00 voucher/canceled edge cases -> severity: warn!
{{ config(severity = 'warn') }}

select
    order_id,
    total_payment_brl,
    payment_count
from {{ ref('int_order_payments_pivoted') }}
where total_payment_brl <= 0
