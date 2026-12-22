{{
  config(
    materialized = 'table'
    )
}}

with supa as (
    select
        henkilo_oid,
        data
    from {{ ref('int_supa_opiskeluoikeus') }}
    where jsonb_array_length(data -> 'yoOpiskeluoikeudet') > 0
),

onr as (
    select
        master_oid,
        henkilo_oid
    from {{ ref('int_onr_henkilo') }}
),

final as (
    select
        onr.master_oid,
        supa.henkilo_oid,
        upper(yoop.obj -> 'yoTutkinto' ->> 'supaTila') = 'VALMIS' as on_ylioppilas,
        (yoop.obj -> 'yoTutkinto' ->> 'valmistumisPaiva')::date as valmistumis_paiva
    from supa
    inner join onr on supa.henkilo_oid = onr.henkilo_oid
    cross join lateral (select jsonb_array_elements(data -> 'yoOpiskeluoikeudet')) as yoop (obj)
)

select * from final
