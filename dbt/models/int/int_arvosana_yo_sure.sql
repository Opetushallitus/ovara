{{
  config(
    materialized = 'table',
    post_hook = "{{ create_pk('henkilo_oid')}}"
    )
}}

with arvosana as (
    select
        suoritus,
        yo_aine,
        arvosana
    from {{ ref('int_sure_arvosana') }}
    where asteikko = 'YO'
),

onr as (
    select
        henkilo_oid,
        master_oid
    from {{ ref('int_onr_henkilo') }}
),

suoritus as (
    select
        resourceid,
        henkilo_oid
    from {{ ref('int_sure_suoritus') }}
    where not poistettu
),

jarjestys as (
    select array['L', 'E', 'M', 'C', 'B', 'A', 'I+', 'I', 'I-', 'I=']::text[] as a
),

-- Valitse aineen paras arvosana master-henkilön ja kaikkien aliasten arvosanoista.
paras_arvosana as (
    select
        onr.master_oid,
        rivi.yo_aine as aine,
        coalesce(
            jarj.a[min(array_position(jarj.a, rivi.arvosana))],
            max(rivi.arvosana)
        ) as arvosana
    from suoritus as suor
    inner join arvosana as rivi on suor.resourceid = rivi.suoritus
    inner join onr on suor.henkilo_oid = onr.henkilo_oid
    cross join jarjestys as jarj
    group by
        onr.master_oid,
        rivi.yo_aine,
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
