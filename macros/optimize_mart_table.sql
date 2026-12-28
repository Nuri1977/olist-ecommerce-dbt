{# Lesson 18: Target-Aware Post-Hook Macro for Databricks Delta Lake OPTIMIZE
   Official docs (v1.12): https://docs.getdbt.com/docs/build/hooks-operations
   - On Databricks prod: compacts small Delta Lake Parquet files after mart builds.
   - On DuckDB dev: executes a harmless no-op so local development stays sub-second! #}

{% macro optimize_mart_table() %}
    {% if target.type == 'databricks' %}
        optimize {{ this }}
    {% else %}
        select 1 as duck_noop_optimize_skipped
    {% endif %}
{% endmacro %}
