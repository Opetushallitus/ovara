{{
    config(
    materialized = 'incremental',
    incremental_strategy= 'distinct_delete+insert',
    unique_key = 'hakemus_oid',
    indexes = [
        {'columns':['hakemus_oid']},
        {'columns':['dw_metadata_stg_stored_at']},
        {'columns':['avain']}
    ],
    )
}}

with source as not materialized (
    select * from {{ ref('int_supa_tieto') }}
    {% if is_incremental() %}
        where dw_metadata_stg_stored_at > (
            select
                coalesce(
                    max(dw_metadata_stg_stored_at),
                    '1900-01-01'::timestamptz
                )
            from {{ this }}
        )
    {% endif %}
)

select * from source
