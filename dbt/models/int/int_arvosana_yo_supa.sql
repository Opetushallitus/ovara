{{
  config(
    materialized = 'table',
    post_hook = "{{ create_pk('henkilo_oid')}}"
    )
}}

with opoi as (
    select
        henkilo_oid,
        data
    from {{ ref('int_supa_opiskeluoikeus') }}
    where jsonb_array_length(data -> 'yoOpiskeluoikeudet') > 0
),

onr as (
    select
        henkilo_oid,
        master_oid
    from {{ ref('int_onr_henkilo') }}
),

jarjestys as (
    select array['L', 'E', 'M', 'C', 'B', 'A', 'I+', 'I', 'I-', 'I=']::text[] as a
),

arvosana_rows as (
    select
        henkilo_oid,
        (aineet_elem -> 'koodi' ->> 'arvo')::text as aine,
        aineet_elem -> 'arvosana' ->> 'arvo' as arvosana
    from opoi
    cross join
        lateral (
            select value as root_elem
            from jsonb_array_elements(opoi.data -> 'yoOpiskeluoikeudet')
            where value -> 'yoTutkinto' ->> 'supaTila' = 'VALMIS'
        ) as yooo
    cross join lateral jsonb_array_elements(root_elem -> 'yoTutkinto' -> 'aineet') as aineet_elem
),

-- Valitse aineen paras arvosana master-henkilön ja kaikkien aliasten arvosanoista.
paras_arvosana as (
    select
        onr.master_oid,
        rivi.aine,
        coalesce(
            jarj.a[min(array_position(jarj.a, rivi.arvosana))],
            max(rivi.arvosana)
        ) as arvosana
    from arvosana_rows as rivi
    inner join onr on rivi.henkilo_oid = onr.henkilo_oid
    cross join jarjestys as jarj
    group by
        onr.master_oid,
        rivi.aine,
        jarj.a
),

arvosanat_master as (
    select
        master_oid,
        jsonb_object_agg(aine, arvosana) as arvosanat
    from paras_arvosana
    group by master_oid
),

final as (
    select
        onr1.henkilo_oid,
        arma.arvosanat
    from arvosanat_master as arma
    inner join onr as onr1 on arma.master_oid = onr1.master_oid
)

select * from final
