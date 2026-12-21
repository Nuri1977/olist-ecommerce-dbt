with payments as (
    select * from {{ ref('stg_order_payments') }}
)

select
    order_id,
    count(*) as payment_count,
    max(payment_installments) as max_installments,
    sum(payment_value_brl) as total_payment_brl,
    sum(case when payment_type = 'credit_card' then payment_value_brl else 0 end) as credit_card_brl,
    sum(case when payment_type = 'boleto' then payment_value_brl else 0 end) as boleto_brl,
    sum(case when payment_type = 'voucher' then payment_value_brl else 0 end) as voucher_brl,
    sum(case when payment_type = 'debit_card' then payment_value_brl else 0 end) as debit_card_brl
from payments
group by 1
