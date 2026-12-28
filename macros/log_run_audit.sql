{# Lesson 18: Standalone dbt Operation & Run Audit Hook
   Invoke directly: dbt run-operation log_run_audit --args '{stage: "manual_check"}' #}

{% macro log_run_audit(stage='run_operation') %}
    {% set env_label = env_var('DBT_ENV_LABEL', target.name) %}
    {{ log("[OLIST AUDIT] stage=" ~ stage ~ " | target=" ~ target.name ~ " | type=" ~ target.type ~ " | env=" ~ env_label ~ " | invocation_id=" ~ invocation_id, info=True) }}
{% endmacro %}
