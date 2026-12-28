-- Lesson 14: Ad-Hoc dbt Analysis (compiled by dbt, never materialized as a table/view!)
-- Official docs (v1.12): https://docs.getdbt.com/docs/build/analyses
-- Question: How sharply do late deliveries crush Olist customer review scores?

with orders as (
    select
        order_id,
        delivery_sla_bucket,
        is_late_delivery
    from {{ ref('stg_orders') }}
),

reviews as (
    select
        order_id,
        review_score
    from {{ ref('stg_order_reviews') }}
)

select
    o.delivery_sla_bucket,
    count(*) as reviewed_orders,
    round(avg(r.review_score), 2) as avg_review_score,
    round(100.0 * sum(case when r.review_score = 1 then 1 else 0 end) / count(*), 1) as pct_one_star,
    round(100.0 * sum(case when r.review_score = 5 then 1 else 0 end) / count(*), 1) as pct_five_star
from orders o
inner join reviews r
    on o.order_id = r.order_id
group by 1
order by avg_review_score desc
