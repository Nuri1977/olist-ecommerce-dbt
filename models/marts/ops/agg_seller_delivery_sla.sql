-- Lesson 17: Incremental Strategy — merge (Ops Seller SLA Scorecard)
-- Official docs (v1.12): https://docs.getdbt.com/docs/build/incremental-strategy
-- Upserts per-seller delivery SLA & GMV scorecards cleanly on DuckDB & Databricks Delta Lake!

{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='seller_id',
        alias='seller_delivery_sla_scorecard',
        on_schema_change='append_new_columns'
    )
}}

with seller_items as (
    select
        i.seller_id,
        i.order_id,
        i.delivery_sla_bucket,
        i.is_late_delivery,
        i.item_price_brl,
        o.avg_review_score
    from {{ ref('fct_order_items') }} i
    left join {{ ref('fct_orders') }} o
        on i.order_id = o.order_id
),

sellers as (
    select
        seller_id,
        seller_city,
        seller_state,
        seller_region
    from {{ ref('dim_sellers') }}
)

select
    s.seller_id,
    s.seller_city,
    s.seller_state,
    s.seller_region,
    count(distinct si.order_id) as total_orders,
    count(*) as total_items,
    sum(case when si.delivery_sla_bucket = 'on_time_or_early' then 1 else 0 end) as on_time_items,
    sum(case when si.delivery_sla_bucket = 'severely_late_8_plus_days' then 1 else 0 end) as severely_late_items,
    round(
        100.0 * sum(case when si.delivery_sla_bucket = 'on_time_or_early' then 1 else 0 end)
        / nullif(count(*), 0),
        2
    ) as on_time_rate_pct,
    round(avg(si.avg_review_score), 2) as avg_seller_review_score,
    coalesce(sum(si.item_price_brl), 0) as total_seller_gmv_brl
from sellers s
left join seller_items si
    on s.seller_id = si.seller_id
group by 1, 2, 3, 4
