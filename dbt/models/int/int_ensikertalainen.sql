{{
  config(
    materialized = 'table',
    indexes = [
        {'columns': ['henkilo_oid','haku_oid']}
    ]
    )
}}

with haut as (
    select haku_oid from {{ ref('int_sure_haut') }}
),

raw as (
    select
        henkilo_oid,
        haku_oid,
        isensikertalainen,
        menettamisenperuste,
        menettamisenpaivamaara,
        null::timestamptz as lahde_aikaleima
    from {{ ref('int_sure_ensikertalainen') }} as sure
    where
        exists (
            select 1 from haut
            where sure.haku_oid = haut.haku_oid
        )

    union all

    -- Samalle henkilölle voi samassa haussa tulla useita (eriäviä) rivejä, jos hänellä on useampi hakemus.
    select
        henkilo_oid,
        haku_oid,
        isensikertalainen,
        menettamisen_peruste,
        menettamisen_paivamaara,
        dw_metadata_source_timestamp_at as lahde_aikaleima
    from {{ ref('int_supa_ensikertalainen') }} as supa
    where
        not exists (
            select 1 from haut
            where supa.haku_oid = haut.haku_oid
        )
),

final as (
    -- Yksi rivi henkilö-haku-paria kohden: valitaan tuorein tieto
    select distinct on (henkilo_oid, haku_oid)
        henkilo_oid,
        haku_oid,
        isensikertalainen,
        menettamisenperuste,
        menettamisenpaivamaara
    from raw
    order by
        henkilo_oid asc,
        haku_oid asc,
        lahde_aikaleima desc nulls last
)

select * from final
