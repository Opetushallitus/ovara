with source as (
    select * from {{ source('ovara', 'valintarekisteri_valinnantulos') }}

    {% if is_incremental() %}

        where dw_metadata_dbt_copied_at > (
            select coalesce(max(dw_metadata_dbt_copied_at), '1899-12-31') from {{ this }}
        )

    {% endif %}
),

raw as (
    select
        data."hakukohdeOid" as hakukohde_oid,
        data."valintatapajonoOid" as valintatapajono_oid,
        data."hakemusOid" as hakemus_oid,
        data."henkiloOid" as henkilo_oid,
        data.valinnantila,
        data."ehdollisestiHyvaksyttavissa" as ehdollisestiHyvaksyttavissa,
        data."ehdollisenHyvaksymisenEhtoKoodi" as ehdollisenHyvaksymisenEhtoKoodi,
        data."ehdollisenHyvaksymisenEhtoFI" as ehdollisenHyvaksymisenEhtoFi,
        data."ehdollisenHyvaksymisenEhtoSV" as ehdollisenHyvaksymisenEhtoSv,
        data."ehdollisenHyvaksymisenEhtoEN" as ehdollisenHyvaksymisenEhtoEn,
        data."valinnantilanKuvauksenTekstiFI" as valinnantilanKuvauksenTekstiFI,
        data."valinnantilanKuvauksenTekstiSV" as valinnantilanKuvauksenTekstiSV,
        data."valinnantilanKuvauksenTekstiEN" as valinnantilanKuvauksenTekstiEN,
        data.julkaistavissa,
        data."hyvaksyttyVarasijalta" as hyvaksyttyVarasijalta,
        data."hyvaksyPeruuntunut" as hyvaksyPeruuntunut,
        data."valinnantilanViimeisinMuutos" as valinnantilanViimeisinMuutos,
        data.muokattu,
        data."deletedAt" as poistettu_aikaleima,
        {{ metadata_columns() }}  --noqa: LXR,PRS, LT02
    from source
    cross join lateral json_to_record(data) as data (
        "hakukohdeOid" text,
        "valintatapajonoOid" text,
        "hakemusOid" text,
        "henkiloOid" text,
        "valinnantila" text,
        "ehdollisestiHyvaksyttavissa" boolean,
        "ehdollisenHyvaksymisenEhtoKoodi" text,
        "ehdollisenHyvaksymisenEhtoFI" text,
        "ehdollisenHyvaksymisenEhtoSV" text,
        "ehdollisenHyvaksymisenEhtoEN" text,
        "valinnantilanKuvauksenTekstiFI" text,
        "valinnantilanKuvauksenTekstiSV" text,
        "valinnantilanKuvauksenTekstiEN" text,
        "julkaistavissa" boolean,
        "hyvaksyttyVarasijalta" text,
        "hyvaksyPeruuntunut" boolean,
        "valinnantilanViimeisinMuutos" timestamptz,
        "muokattu" timestamptz,
        "deletedAt" timestamptz
    )
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key (['hakukohde_oid','valintatapajono_oid','hakemus_oid']) }}
            as valinnantulos_id,
        *
    from raw
)

select * from final
