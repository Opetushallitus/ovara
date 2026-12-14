{{
  config(
    materialized = 'table',
    indexes = [
        {'columns': ['organisaatio_oid']}
    ]
    )
}}

with koulutus as (
    select * from {{ ref('int_koulutus') }}
),

final as (
    select
        koulutus_oid,
        koulutus_nimi ->> 'fi' as koulutus_nimi_fi,
        koulutus_nimi ->> 'sv' as koulutus_nimi_sv,
        koulutus_nimi ->> 'en' as koulutus_nimi_en,
        organisaatio_oid,
        externalid as ulkoinen_tunniste,
        johtaatutkintoon as johtaa_tutkintoon,
        koulutustyyppi,
        koulutuksetkoodiuri as koulutukset_koodiuri,
        tila,
        esikatselu,
        tarjoajat,
        julkinen,
        kielivalinta,
        sorakuvausid,
        tyyppi,
        kuvaus ->> 'fi' as koulutus_kuvaus_fi,
        kuvaus ->> 'sv' as koulutus_kuvaus_sv,
        kuvaus ->> 'en' as koulutus_kuvaus_en,
        lisatiedot,
        tutkinnonosat,
        koulutusalakoodiurit as koulutusala_koodiurit,
        tutkintonimikekoodiurit as tutkintonimike_koodiurit,
        opintojenlaajuusyksikkokoodiuri as opintojen_laajuus_yksikko_koodiuri,
        opintojenlaajuusnumero as opintojen_laajuus_numero,
        opintojenlaajuusnumeromin as opintojen_laajuus_numero_min,
        opintojenlaajuusnumeromax as opintojen_laajuus_numero_max,
        isavoinkorkeakoulutus as onko_avoin_korkeakoulutus,
        tunniste,
        opinnontyyppikoodiuri as opinnon_tyyppi_koodiuri,
        korkeakoulutustyypit as korkeakoulutus_tyypit,
        osaamisalakoodiuri as osaamisala_koodiuri,
        erikoistumiskoulutuskoodiuri as erikoistumiskoulutus_koodiuri,
        linkkieperusteisiin as linkki_eperusteisiin,
        teemakuva,
        eperusteid,
        luokittelutermit,
        eqf,
        nqf,
        osaamismerkkikoodiuri as osaamismerkki_koodiuri,
        osaamistavoitteet ->> 'fi' as osaamistavoite_fi,
        osaamistavoitteet ->> 'sv' as osaamistavoite_sv,
        osaamistavoitteet ->> 'en' as osaamistavoite_en,
        case
            when length(koulutus_oid) = 35
                then 'kouta'
            else 'tarjonta'
        end as lahdejarjestelma
    from koulutus
)

select * from final
