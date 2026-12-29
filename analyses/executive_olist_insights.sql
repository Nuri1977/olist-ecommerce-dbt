-- Lesson 24 (Course Finale): Final Executive Olist E-Commerce Insights
-- Queries our finished, contracted, versioned public Star Schema (fct_orders v2 + fct_order_items + dim_customers).

with kpis as (
    select
        count(*) as total_orders,
        count(distinct customer_unique_id) as unique_customers,
        round(sum(total_payment_brl), 2) as total_gmv_brl,
        round(avg(total_payment_brl), 2) as avg_order_value_brl,
        round(avg(avg_review_score), 2) as avg_review_score,
        round(100.0 * sum(case when delivery_sla_bucket = 'on_time_or_early' then 1 else 0 end) / count(*), 2) as on_time_rate_pct
    from {{ ref('fct_orders', v=2) }}
),

top_categories as (
    select
        product_category_en,
        count(*) as items_sold,
        round(sum(total_item_amount_brl), 2) as category_gmv_brl
    from {{ ref('fct_order_items') }}
    group by 1
    order by category_gmv_brl desc
    limit 5
)

select
    'EXECUTIVE_SUMMARY' as section,
    cast(total_orders as varchar) as metric_1,
    cast(unique_customers as varchar) as metric_2,
    cast(total_gmv_brl as varchar) as metric_3,
    cast(avg_order_value_brl as varchar) as metric_4,
    cast(avg_review_score as varchar) as metric_5,
    cast(on_time_rate_pct as varchar) as metric_6
from kpis
union all
select
    'TOP_CATEGORY:' || product_category_en as section,
    cast(items_sold as varchar) as metric_1,
    cast(category_gmv_brl as varchar) as metric_2,
    null, null, null, null
from top_categories
