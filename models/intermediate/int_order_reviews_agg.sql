-- Lesson 15: Ephemeral Materialization Example
-- Official docs (v1.12): https://docs.getdbt.com/docs/build/materializations
-- Compiled inline as a CTE into downstream models (zero table or view created in DuckDB/Databricks!).

{{ config(materialized='ephemeral') }}

select
    order_id,
    round(avg(review_score), 2) as avg_review_score,
    count(*) as review_count
from {{ ref('stg_order_reviews') }}
group by 1
