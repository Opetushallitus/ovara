{{
  config(
    materialized = 'table',
    indexes = [
        {'columns':['hakukohde_henkilo_id']}
    ]
    )
}}

with uusin as (
    select distinct on (hakukohde_henkilo_id) * from {{ ref('dw_valintarekisteri_hyvaksyttyjulkaistuhakutoive') }}
    order by hakukohde_henkilo_id asc, muokattu desc
),

raw as (
    -- VTS:n poistama rivi on avaimen uusin versio; poisto ei saa tuoda vanhempaa versiota takaisin.
    select * from uusin
    where poistettu_aikaleima is null
),

final as (
    select
        hakukohde_henkilo_id,
        hakukohde_oid,
        henkilo_oid,
        hyvaksyttyjajulkaistu
    from raw
)

select * from final
