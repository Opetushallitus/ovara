{{
  config(
    materialized = 'table',
    indexes = [
        {'columns': ['hakukohde_oid']},
        {'columns': ['yos']}
    ]
    )
}}

with hakukohde as (
    select * from {{ ref('int_kouta_hakukohde') }}
),

hakukohde_koulutusaste as (
    select * from {{ ref('int_hakukohde_koulutusaste') }}
),

hakukohde_nimet as (
    select
        jarjestyspaikka_oid,
        oppilaitos
    from {{ ref('int_organisaatio_hakukohteiden_nimet') }}
),

final as (
    select
        hako.hakukohde_oid,
        hako.toteutus_oid,
        hako.haku_oid,
        hako.jarjestyspaikka_oid,
        hani.oppilaitos as oppilaitos_oid,
        hako.ulkoinen_tunniste,
        hako.hakukohde_nimi ->> 'fi' as hakukohde_nimi_fi,
        hako.hakukohde_nimi ->> 'sv' as hakukohde_nimi_sv,
        hako.hakukohde_nimi ->> 'en' as hakukohde_nimi_en,
        hako.organisaatio_oid,
        hako.valintaperuste_id,
        hako.tila,
        hako.esikatselu,
        hako.hakukohdekoodiuri as hakukohde_koodiuri,
        hako.hakulomaketyyppi as hakulomake_tyyppi,
        hako.hakulomakeataruid as hakulomake_ataru_id,
        hako.hakulomakekuvaus ->> 'fi' as hakulomake_kuvaus_fi,
        hako.hakulomakekuvaus ->> 'sv' as hakulomake_kuvaus_sv,
        hako.hakulomakekuvaus ->> 'en' as hakulomake_kuvaus_en,
        hako.hakulomakelinkki ->> 'fi' as hakulomake_linkki_fi,
        hako.hakulomakelinkki ->> 'sv' as hakulomake_linkki_sv,
        hako.hakulomakelinkki ->> 'en' as hakulomake_linkki_en,
        hako.kaytetaanhaunhakulomaketta as kaytetaan_haun_hakulomaketta,
        hako.pohjakoulutusvaatimuskoodiurit as pohjakoulutusvaatimus_koodiurit,
        hako.pohjakoulutusvaatimustarkenne ->> 'fi' as pohjakoulutusvaatimus_tarkenne_fi,
        hako.pohjakoulutusvaatimustarkenne ->> 'sv' as pohjakoulutusvaatimus_tarkenne_sv,
        hako.pohjakoulutusvaatimustarkenne ->> 'en' as pohjakoulutusvaatimus_tarkenne_en,
        hako.muupohjakoulutusvaatimus as muu_pohjakoulutusvaatimus,
        hako.toinenasteonkokaksoistutkinto as toinen_aste_onko_kaksoistutkinto,
        hako.kaytetaanhaunaikataulua as kaytetaan_haun_aikataulua,
        hako.liitteetonkosamatoimitusaika as liitteet_onko_sama_toimitusaika,
        hako.liitteetonkosamatoimitusosoite as liitteet_onko_sama_toimitusosoite,
        hako.liitteidentoimitusaika as liitteiden_toimitusaika,
        hako.liitteidentoimitustapa as liitteiden_toimitustapa,
        hako.liitteidentoimitusosoite as liitteiden_toimitusosoite,
        hako.liitteet,
        hako.valintakokeet,
        hako.hakuajat,
        hako.valintakokeidenyleiskuvaus ->> 'fi' as valintakokeiden_yleiskuvaus_fi,
        hako.valintakokeidenyleiskuvaus ->> 'sv' as valintakokeiden_yleiskuvaus_sv,
        hako.valintakokeidenyleiskuvaus ->> 'en' as valintakokeiden_yleiskuvaus_en,
        hako.valintaperusteenvalintakokeidenlisatilaisuudet as valintaperusteen_valintakokeiden_lisatilaisuudet,
        hako.kynnysehto ->> 'fi' as kynnysehto_fi,
        hako.kynnysehto ->> 'sv' as kynnysehto_sv,
        hako.kynnysehto ->> 'en' as kynnysehto_en,
        hako.kaytetaanhaunalkamiskautta as kaytetaan_haun_alkamiskautta,
        (hako.koulutuksenalkamiskausi ->> 'koulutuksenAlkamispaivamaara')::timestamptz as koulutuksen_alkamispaivamaara,
        (hako.koulutuksenalkamiskausi ->> 'koulutuksenAlkamisvuosi')::int as koulutuksen_alkamisvuosi,
        hako.koulutuksenalkamiskausi ->> 'koulutuksenAlkamiskausiKoodiUri' as koulutuksen_alkamiskausiuri,
        hako.aloituspaikat,
        hako.aloituspaikat_ensikertalaisille,
        hako.aloituspaikat_kuvaus ->> 'fi' as aloituspaikat_kuvaus_fi,
        hako.aloituspaikat_kuvaus ->> 'sv' as aloituspaikat_kuvaus_sv,
        hako.aloituspaikat_kuvaus ->> 'en' as aloituspaikat_kuvaus_en,
        hako.hakukohteenlinja as hakukohteen_linja,
        hako.painotetutarvosanat as painotetut_arvosanat,
        hako.uudenopiskelijanurl ->> 'fi' as uuden_opiskelijan_url_fi,
        hako.uudenopiskelijanurl ->> 'sv' as uuden_opiskelijan_url_sv,
        hako.uudenopiskelijanurl ->> 'en' as uuden_opiskelijan_url_en,
        hako.jarjestaaurheilijanammkoulutusta as jarjestaa_urheilijan_ammkoulutusta,
        hako.kielivalinta,
        hako.hakukohteenlinja -> 'alinHyvaksyttyKeskiarvo' as alin_hyvaksytty_keskiarvo,
        hate.koulutusasteet,
        hako.yos,
        hako.yps,
        hako.paatelty_alkamiskausi ->> 'kausiUri' as paatelty_alkamiskausi,
        (hako.paatelty_alkamiskausi ->> 'vuosi')::int as paatelty_alkamisvuosi,
        (hako.paatelty_alkamisajankohta ->> 'pvm')::date as paatelty_alkamisajankohta,
        coalesce(
            (hako.paatelty_alkamisajankohta ->> 'henkilokohtainenSuunnitelma')::boolean,
            false
        ) as paatelty_henkilokohtainen_suunnitelma,
        case
            when length(hako.hakukohde_oid) = 35
                then 'kouta'
            else 'tarjonta'
        end as lahdejarjestelma
    from hakukohde as hako
    left join hakukohde_koulutusaste as hate on hako.hakukohde_oid = hate.hakukohde_oid
    left join hakukohde_nimet as hani on hako.jarjestyspaikka_oid = hani.jarjestyspaikka_oid
)

select * from final
