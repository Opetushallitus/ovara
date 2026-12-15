{{
  config(
    materialized = 'incremental',
    unique_key = 'hakemus_oid',
    incremental_strategy = 'delete+insert',
    indexes = [
        {'columns':['haku_oid']},
        {'columns':['henkilo_oid']}
    ]

    )
}}

with
{% if is_incremental() %}
    max_timestamp as materialized (
        select coalesce(
            (select max(dw_metadata_dw_stored_at) - interval '5 seconds' from {{ this }}),
            '1900-01-01'::timestamp
        ) as max_dw_metadata_dw_stored_at
    ),
{% endif %}

hakemus as (
    select
        hakemus_oid,
        versio_id,
        lomake_id,
        lomakeversio_id,
        luotu,
        tila,
        jatetty,
        kieli,
        haku_oid,
        hakukohde,
        henkilo_oid,
        etunimet,
        kutsumanimi,
        sukunimi,
        hetu,
        lahiosoite,
        postinumero,
        postitoimipaikka,
        ulk_kunta,
        kotikunta,
        asuinmaa,
        sukupuoli,
        kansalaisuus,
        sahkoinenviestintalupa,
        koulutusmarkkinointilupa,
        valintatuloksen_julkaisulupa,
        asiointikieli,
        sahkoposti,
        puhelin,
        pohjakoulutuksen_maa_toinen_aste,
        hakemusmaksut,
        muokattu,
        poistettu,
        hakemusmaksun_tila,
        kiinnostunut_oppisopimuksesta,
        pohjakoulutus_kk,
        pohjakoulutus_kk_valmistumisvuosi,
        -- Kuten Atarun Surelle antama kkPohjakoulutusLomake (kk-base-educations-pohjakoulutuskklomake):
        -- uuden moduulin vastaukset vastausjärjestyksessä, sitten vanhan moduulin koodit niistä kysymyksistä,
        -- joiden ensimmäinen vastaus ei ole tyhjä. Toistot poistetaan, ensimmäinen esiintymä jää.
        (
            select jsonb_agg(uniikit.koodi order by uniikit.jarj)
            from (
                select distinct on (kaikki.koodi)
                    kaikki.koodi,
                    kaikki.jarj
                from (
                    select
                        uusi.koodi,
                        uusi.jarj
                    from
                        jsonb_array_elements_text(
                            case
                                when jsonb_typeof(ataru.tiedot -> 'higher-completed-base-education') = 'array'
                                    then ataru.tiedot -> 'higher-completed-base-education'
                                else '[]'::jsonb
                            end
                        ) with ordinality as uusi (koodi, jarj)
                    union all
                    select
                        vanha.koodi,
                        1000 + vanha.jarj as jarj
                    from (
                        values
                        (1, 'pohjakoulutus_kk', 'higher-education-qualification-in-finland-year-and-date'),
                        (2, 'pohjakoulutus_avoin', 'studies-required-by-higher-education-field'),
                        (3, 'pohjakoulutus_ulk', 'higher-education-qualification-outside-finland-year-and-date'),
                        (4, 'pohjakoulutus_muu', 'other-eligibility-year-of-completion')
                    ) as vanha (jarj, koodi, kentta)
                    -- Atarun tapaan vain sisäkkäinen vastaus. Tarkistus tarvitaan, koska jsonb-skalaarista
                    -- ->> 0 palauttaa skalaarin itsensä.
                    where
                        jsonb_typeof(ataru.tiedot -> vanha.kentta -> 0) = 'array'
                        and coalesce(btrim(ataru.tiedot -> vanha.kentta -> 0 ->> 0), '') <> ''
                ) as kaikki
                order by kaikki.koodi, kaikki.jarj
            ) as uniikit
        ) as pohjakoulutus_kk_lomake,
        dw_metadata_dw_stored_at
    from {{ ref('int_ataru_hakemus') }} as ataru
    {% if is_incremental() %}
        cross join max_timestamp
        where dw_metadata_dw_stored_at >= max_dw_metadata_dw_stored_at
    {% endif %}
),

ensikertalainen as (
    select * from {{ ref('int_ensikertalainen') }}
),

pohjakoulutus as (
    select * from {{ ref('int_pohjakoulutus') }}
),

kansalaisuus as (
    select
        hakemus_oid,
        jsonb_agg(kansalaisuus_puhd) as kansalaisuus
    from hakemus as hake
    cross join lateral jsonb_array_elements(hake.kansalaisuus) as kansalaisuudet
    cross join lateral jsonb_array_elements(kansalaisuudet) as kansalaisuus_puhd
    group by hakemus_oid

),

final as (
    select
        hake.hakemus_oid,
        hake.versio_id,
        hake.lomake_id,
        hake.lomakeversio_id,
        hake.luotu,
        hake.tila,
        hake.jatetty,
        hake.kieli,
        hake.haku_oid,
        hake.hakukohde,
        hake.henkilo_oid,
        hake.etunimet,
        hake.kutsumanimi,
        hake.sukunimi,
        hake.hetu,
        hake.lahiosoite,
        hake.postinumero,
        hake.postitoimipaikka,
        hake.ulk_kunta,
        hake.kotikunta,
        hake.asuinmaa,
        hake.sukupuoli,
        kans.kansalaisuus,
        hake.sahkoinenviestintalupa,
        hake.koulutusmarkkinointilupa,
        hake.valintatuloksen_julkaisulupa,
        hake.asiointikieli,
        hake.sahkoposti,
        hake.puhelin,
        hake.pohjakoulutuksen_maa_toinen_aste,
        hake.hakemusmaksut,
        hake.muokattu,
        hake.poistettu,
        hake.hakemusmaksun_tila,
        hake.kiinnostunut_oppisopimuksesta,
        hake.pohjakoulutus_kk,
        hake.pohjakoulutus_kk_valmistumisvuosi,
        hake.pohjakoulutus_kk_lomake,
        enke.isensikertalainen,
        enke.menettamisenperuste as ensikertalaisuuden_menettämisperuste,
        enke.menettamisenpaivamaara as ensikertalaisuuden_menettämisen_paivamaara,
        poko.pohjakoulutus,
        poko.pohjakoulutus_nimi ->> 'fi' as pohjakoulutus_nimi_fi,
        poko.pohjakoulutus_nimi ->> 'sv' as pohjakoulutus_nimi_sv,
        poko.pohjakoulutus_nimi ->> 'en' as pohjakoulutus_nimi_en,
        case
            when length(hake.hakemus_oid) = 35
                then 'ataru'
            else 'haku_appp'
        end as lahdejarjestelma,
        hake.dw_metadata_dw_stored_at
    from hakemus as hake
    inner join kansalaisuus as kans on hake.hakemus_oid = kans.hakemus_oid
    left join ensikertalainen as enke on hake.haku_oid = enke.haku_oid and hake.henkilo_oid = enke.henkilo_oid
    left join pohjakoulutus as poko on hake.hakemus_oid = poko.hakemus_oid
)

select * from final
