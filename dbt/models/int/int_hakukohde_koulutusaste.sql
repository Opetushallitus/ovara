{{
  config(
    materialized = 'table'
    )
}}

with hakukohde as (
    select
        hakukohde_oid,
        toteutus_oid
    from {{ ref('int_hakukohde') }}
),

toteutus as (
    select
        toteutus_oid,
        koulutus_oid
    from {{ ref('int_kouta_toteutus') }}
),

koulutus as (
    select
        koulutus_oid,
        koulutuksetkoodiuri
    from {{ ref('int_koulutus') }}
),

alat_ja_asteet as (
    select
        versioitu_koodiuri,
        kansallinenkoulutusluokitus2016koulutusastetaso2
    from {{ ref('int_koodisto_koulutus_alat_ja_asteet') }}
),

koulutusaste as (
    select
        koul.koulutus_oid,
        jsonb_agg(distinct alas.kansallinenkoulutusluokitus2016koulutusastetaso2) as koulutusasteet
    from koulutus as koul
    cross join lateral jsonb_array_elements_text(koul.koulutuksetkoodiuri) as j (koodi)
    inner join alat_ja_asteet as alas on j.koodi = alas.versioitu_koodiuri
    group by 1
),

final as (
    select
        hako.hakukohde_oid,
        koas.koulutusasteet
    from hakukohde as hako
    inner join toteutus as tote on hako.toteutus_oid = tote.toteutus_oid
    inner join koulutusaste as koas on tote.koulutus_oid = koas.koulutus_oid
)

select * from final
