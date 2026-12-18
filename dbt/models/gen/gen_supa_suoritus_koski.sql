{{
  config(
    materialized = 'table',
    indexes = [
        {'columns': ['henkilo_oid']}
    ]
    )
}}

with source as (
    select * from {{ ref('int_supa_opiskeluoikeus_perusopetus') }}
)

select * from source
