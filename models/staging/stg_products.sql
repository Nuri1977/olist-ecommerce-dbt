with source as (
    select * from {{ source('olist_raw', 'olist_products_dataset') }}
),

translations as (
    select * from {{ ref('product_category_name_translation') }}
),

cleaned as (
    select
        s.product_id,
        coalesce(t.product_category_name_english, s.product_category_name, 'uncategorized') as product_category_en,
        s.product_category_name as product_category_pt,
        cast(s.product_weight_g as integer) as product_weight_g,
        cast(s.product_length_cm as integer) as product_length_cm,
        cast(s.product_height_cm as integer) as product_height_cm,
        cast(s.product_width_cm as integer) as product_width_cm
    from source s
    left join translations t
        on s.product_category_name = t.product_category_name
)

select * from cleaned
