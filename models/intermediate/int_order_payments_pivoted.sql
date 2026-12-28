-- Lesson 07: Intermediate Model — Pivot Multi-Row Payments to 1 Row per order_id
-- Solves the +4,446 payment fan-out trap uncovered in Lesson 4!
-- Uses {{ ref('stg_order_payments') }} so dbt wires lineage & build order automatically.

with payments as (
    select * from {{ ref('stg_order_payments') }}
),

pivoted as (
    select
        order_id,
        count(*) as payment_count,
        max(payment_installments) as max_installments,
        sum(payment_value_brl) as total_payment_brl,
        sum(case when payment_type = 'credit_card' then payment_value_brl else 0 end) as credit_card_brl,
        sum(case when payment_type = 'boleto' then payment_value_brl else 0 end) as boleto_brl,
        sum(case when payment_type = 'voucher' then payment_value_brl else 0 end) as voucher_brl,
        sum(case when payment_type = 'debit_card' then payment_value_brl else 0 end) as debit_card_brl,
        case
            when sum(case when payment_type = 'voucher' then 1 else 0 end) > 0
            then true
            else false
        end as uses_voucher
    from payments
    group by 1
)

select * from pivoted
