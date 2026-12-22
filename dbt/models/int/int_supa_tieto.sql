{{
  config(
    materialized = 'incremental',
    incremental_strategy= 'delete+insert',
    unique_key = 'hakemus_oid',
    unlogged=true,
    indexes = [
        {'columns':['hakemus_oid']},
        {'columns':['dw_metadata_stg_stored_at']}
    ],
    pre_hook = "set enable_seqscan = off;",
    post_hook = "set enable_seqscan = on;"
    )
}}
-- Hakemuksen uusi versio korvaa kaikki sen aiemmat rivit (unique_key = hakemus_oid).
-- Rajaus tehdään dw_metadata_stg_stored_at:lla, koska int_supa_valintadata päivittää
-- hakemuksen rivin paikallaan eikä dw_metadata_dw_stored_at silloin muutu.
with source as (
    select
        hakemus_oid,
        keyvalues,
        dw_metadata_stg_stored_at
    from {{ ref('int_supa_valintadata') }}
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

select
    hakemus_oid,
    rivi.key as avain,
    rivi.value as arvo,
    vada.dw_metadata_stg_stored_at
from source as vada
cross join lateral jsonb_each(vada.keyvalues) as rivi (key, value)
