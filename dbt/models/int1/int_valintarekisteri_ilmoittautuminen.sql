{{
  config(
    materialized='table',
    indexes = [
        {'columns': ['hakukohde_henkilo_id']}
    ]
    )
}}

with uusin as (
    select distinct on (ilmoittautuminen_id) * from {{ ref('dw_valintarekisteri_ilmoittautuminen') }}
    order by ilmoittautuminen_id asc, muokattu desc
),

raw as (
    -- VTS:n poistama rivi on avaimen uusin versio; poisto ei saa tuoda vanhempaa versiota takaisin.
    select * from uusin
    where poistettu_aikaleima is null
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(
        ['hakukohde_oid',
        'henkilo_oid']
        ) }} as hakukohde_henkilo_id,
        ilmoittautuminen_id,
        hakukohde_oid,
        henkilo_oid,
        ilmoittaja,
        selite,
        tila
    from raw
)

select * from final
