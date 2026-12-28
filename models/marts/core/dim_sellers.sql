-- Lesson 15: Core Mart Dimension — dim_sellers (Materialized as TABLE via dbt_project.yml)
-- Joins active SCD Type 2 seller records (dbt_valid_to is null) with Brazilian IBGE regions & sales metrics.

with active_sellers as (
    select
        seller_id,
        seller_zip_code_prefix,
        seller_city,
        seller_state
    from {{ ref('sellers_snapshot') }}
    where dbt_valid_to is null
),

regions as (
    select
        state_code,
        state_name,
        region_name
    from {{ ref('br_state_regions') }}
),

seller_sales as (
    select
        seller_id,
        count(distinct order_id) as total_orders_fulfilled,
        count(*) as total_items_sold,
        sum(item_price_brl) as total_gmv_brl,
        sum(freight_value_brl) as total_freight_brl
    from {{ ref('stg_order_items') }}
    group by 1
)

select
    s.seller_id,
    s.seller_zip_code_prefix,
    s.seller_city,
    s.seller_state,
    coalesce(r.state_name, s.seller_state) as seller_state_name,
    coalesce(r.region_name, 'Unknown') as seller_region,
    coalesce(ss.total_orders_fulfilled, 0) as total_orders_fulfilled,
    coalesce(ss.total_items_sold, 0) as total_items_sold,
    coalesce(ss.total_gmv_brl, 0) as total_gmv_brl,
    coalesce(ss.total_freight_brl, 0) as total_freight_brl
from active_sellers s
left join regions r on s.seller_state = r.state_code
left join seller_sales ss on s.seller_id = ss.seller_id
