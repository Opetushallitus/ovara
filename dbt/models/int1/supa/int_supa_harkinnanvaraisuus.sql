{{
    config(
        materialized = 'incremental',
        unique_key = 'hakemus_oid',
        incremental_strategy = 'distinct_delete+insert',
        indexes = [
        {"columns": ["dw_metadata_stg_stored_at"]},
        {"columns": ["hakemus_oid"]}
            ],
        post_hook = [
            """delete from {{ this }} a
            where exists (
            select 1
            from {{ ref('int_ataru_hakemus') }} b
            where b.hakemus_oid = a.hakemus_oid and b.tila <> 'active'
            );"""
        ]
    )
}}

with raw as (
    select * from {{ ref('dw_supa_harkinnanvaraisuus') }}
    {% if is_incremental() %}
        -- Supa lähettää tiedot päivittäin uudelleen, ja dw päivittää hakemuksen rivin paikallaan.
        -- Päivityksessä vain dw_metadata_stg_stored_at muuttuu, joten rajaus tehdään sillä.
        where dw_metadata_stg_stored_at > (
            select
                coalesce(
                    max(dw_metadata_stg_stored_at),
                    '1900-01-01'
                )
            from {{ this }}
        )
    {% endif %}
),

int as (
    select
        hakemus_oid,
        hava.value ->> 'hakukohdeOid' as hakukohde_oid,
        hava.value ->> 'harkinnanvaraisuudenSyy' as harkinnanvaraisuus_syy,
        (hava.value ->> 'yliajettu')::bool as harkinnanvaraisuus_yliajettu,
        dw_metadata_source_timestamp_at,
        dw_metadata_stg_stored_at,
        dw_metadata_dbt_copied_at,
        dw_metadata_filename,
        dw_metadata_file_row_number,
        dw_metadata_dw_stored_at
    from raw as hark
    cross join lateral json_array_elements(
        hark.data -> 'harkinnanvaraisuudet'
    ) as hava (value)
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(
                ['hakemus_oid',
                'hakukohde_oid']
            ) }} as hakutoive_id,
        *
    from int
)

select * from final
