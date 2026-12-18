{{
  config(
    materialized = 'incremental',
    incremental_strategy = 'distinct_delete+insert',
    unique_key = 'henkilo_oid',
    indexes = [
        {'columns': ['henkilo_oid']},
        {'columns': ['dw_metadata_stg_stored_at']},
        {'columns': ['dw_metadata_dw_stored_at']}
    ],
    pre_hook = [
        "set local default_toast_compression = 'lz4'",
        "set local enable_mergejoin = off;"
        ],
    post_hook = [
        "{{ create_pk('henkilo_oid') }}",
        "create index if not exists ix_supa_opiskeluoikeus_yo on {{ this }} (henkilo_oid) where jsonb_array_length(data -> 'yoOpiskeluoikeudet') > 0;",
        "create index if not exists ix_supa_opiskeluoikeus_kk on {{ this }} (dw_metadata_dw_stored_at, henkilo_oid) where jsonb_array_length(data -> 'kkOpiskeluoikeudet') > 0;"
        "create index if not exists ix_supa_opiskeluoikeus_kk_flat on {{ this }} (dw_metadata_stg_stored_at, henkilo_oid) where jsonb_array_length(data -> 'kkSuorituksetFlat') > 0;"
        ]
    )
}}

with source as (
    select
        {{ dbt_utils.star(from=ref('dw_supa_opiskeluoikeus'), except=['data']) }},
        data::jsonb
    from {{ ref('dw_supa_opiskeluoikeus') }}
    {% if is_incremental() %}
        where dw_metadata_stg_stored_at > coalesce(
            (select max(dw_metadata_stg_stored_at) from {{ this }}), '1900-01-01'
        )
    {% endif %}
    )

select
    *
from source
