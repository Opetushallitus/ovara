{{
  config(
    materialized = 'incremental',
    incremental_strategy = 'merge',
    unique_key = 'henkilo_oid',
    indexes = [
        {'columns': ['henkilo_oid']},
        {'columns': ['muokattu']}
    ]
    )
}}

with raw as (
    select distinct on (henkilo_oid) * from {{ ref('stg_onr_henkilo') }}
    order by henkilo_oid asc, muokattu desc
),

final as (
    select
        *,
        current_timestamp as dw_metadata_dw_stored_at
    from raw
)


select * from final
