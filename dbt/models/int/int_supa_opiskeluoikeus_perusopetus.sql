{{
    config (
        materialized = 'incremental',
        incremental_strategy = 'distinct_delete+insert',
        unique_key = 'henkilo_oid',
        indexes = [
            {'columns': ['dw_metadata_stg_stored_at']},
            {'columns': ['henkilo_oid']}
        ],
        pre_hook = "set local enable_memoize = off"
    )
}}

with source as (
    select
        *,
        data -> 'perusopetuksenOpiskeluoikeudet' as opoi
    from {{ ref('int_supa_opiskeluoikeus') }}
    {% if is_incremental() %}
        where dw_metadata_stg_stored_at > coalesce(
            (select max(dw_metadata_stg_stored_at) from {{ this }}), '1900-01-01'
        )
    {% endif %}
),

final as (
    select
        -- opiskeluoikeus
        sorc.henkilo_oid,
        peoi.opiskeluoikeus ->> 'entiteetinTyyppi' as opiskeluoikeus_entiteetin_tyyppi,
        nullif(peoi.opiskeluoikeus -> 'metadata', 'null'::jsonb) as opiskeluoikeus_metadata,
        (peoi.opiskeluoikeus ->> 'tunniste')::uuid as opiskeluoikeus_tunniste,
        peoi.opiskeluoikeus ->> 'oid' as opiskeluoikeus_oid,
        nullif(peoi.opiskeluoikeus -> 'lisatiedot', 'null'::jsonb) as opiskeluoikeus_lisatiedot,
        peoi.opiskeluoikeus ->> 'tila' as opiskeluoikeus_tila,
        nullif(peoi.opiskeluoikeus -> 'jaksot', 'null'::jsonb) as opiskeluoikeus_jaksot,

        -- suoritus
        suor.suoritus ->> 'entiteetinTyyppi' as suoritus_entiteetin_tyyppi,
        (suor.suoritus ->> 'tunniste')::uuid as suoritus_tunniste,
        (suor.suoritus ->> 'versioTunniste')::uuid as suoritus_versio_tunniste,
        suor.suoritus -> 'oppilaitos' as suoritus_oppilaitos,
        suor.suoritus ->> 'luokka' as suoritus_luokka,
        suor.suoritus -> 'koskiTila' as suoritus_koski_tila,
        suor.suoritus ->> 'supaTila' as suoritus_supa_tila,
        suor.suoritus -> 'suoritusKieli' ->> 'arvo' as suoritus_kieli,
        suor.suoritus -> 'koulusivistyskieli' as suoritus_koulusivistys_kieli,
        suor.suoritus ->> 'yksilollistaminen' as suoritus_yksilollistaminen,
        (suor.suoritus ->> 'aloitusPaivamaara')::date as suoritus_aloitus_paivamaara,
        (suor.suoritus ->> 'vahvistusPaivamaara')::date as suoritus_vahvistus_paivamaara,
        suor.suoritus -> 'aineet' as suoritus_aineet,
        suor.suoritus -> 'lahtokoulut' as suoritus_lahtokoulut,
        (suor.suoritus ->> 'syotetty')::bool as suoritus_syotetty,
        (suor.suoritus ->> 'vuosiluokkiinSitoutumatonOpetus')::bool as suoritus_vuosiluokkiin_sitoutumaton_opetus,
        suor.suoritus ->> 'luokkaAste' as suoritus_luokka_aste,
        dw_metadata_stg_stored_at
    from source as sorc
    cross join lateral jsonb_array_elements(opoi) as peoi (opiskeluoikeus)
    cross join lateral jsonb_array_elements(peoi.opiskeluoikeus -> 'suoritukset') as suor (suoritus)
)

select * from final
