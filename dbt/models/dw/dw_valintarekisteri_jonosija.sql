{{
    config(
        materialized = 'incremental',
        incremental_strategy = 'merge',
        unique_key = 'jonosija_id',
        indexes = [
        {'columns': ['jonosija_id']}
        ]
    )
}}

with source as (
    select distinct on (jono.jonosija_id) jono.*
    from {{ ref('stg_valintarekisteri_jonosija') }} as jono
    inner join {{ ref('int_sijoitteluajo') }} as siaj
        on jono.valintatapajono_oid = siaj.valintatapajono_oid and jono.sijoitteluajo_id = siaj.sijoitteluajo_id
    {% if is_incremental() %}
        where jono.dw_metadata_stg_stored_at > coalesce(
            (select max(this.dw_metadata_stg_stored_at) from {{ this }} as this),
            '1900-01-01'
        )
    {% endif %}
    order by
        jono.jonosija_id asc,
        jono.muokattu desc
)

select
    *,
    current_timestamp as dw_metadata_dw_stored_at
from source
