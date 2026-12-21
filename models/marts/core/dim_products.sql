with products as (
    select * from {{ ref('stg_products') }}
),

item_stats as (
    select
        product_id,
        count(*) as units_sold,
        sum(item_price_brl) as gross_sales_brl,
        avg(item_price_brl) as avg_unit_price_brl
    from {{ ref('stg_order_items') }}
    group by 1
)

select
    p.product_id,
    p.product_category_en,
    p.product_category_pt,
    p.product_weight_g,
    coalesce(s.units_sold, 0) as units_sold,
    coalesce(s.gross_sales_brl, 0) as gross_sales_brl,
    s.avg_unit_price_brl
from products p
left join item_stats s on p.product_id = s.product_id
