{{
  config(
    materialized = 'incremental',
    unique_key = ['date_prod', 'agent_name'],
    on_schema_change = 'fail'
  )
}}

with total_calls_per_day as (
    select
        agent as agent_name,
        date as call_date,
        sum(nb_appels) as total_nombre_appel_entrant_sortant
    from {{ ref('fct_appels_cf') }}
    group by 1, 2
),

riq_tasks as (
    select
        t.owner_id,
        date(t.created_at) as task_date,
        count(distinct t.opportunity_id) as nb_riq,
        count(distinct if(opp.dim_sales_status = 'En cours', t.opportunity_id, null)) as nb_riq_actives,
        count(distinct if(opp.dim_sales_status = 'Abandon', t.opportunity_id, null)) as nb_riq_abandon,
        count(distinct if(t.status in ('CORE_PKL_Completed', 'Completed'), t.opportunity_id, null)) as nb_riq_traite,
        count(distinct if(date(opp.date_vente) > date(t.created_at), t.opportunity_id, null)) as nb_opp_converted_post_riq
    from {{ ref('stg_data_edg__silver_sf_task') }} t
    left join {{ ref('stg_data_edg__opportunity_perfco') }} opp on t.opportunity_id = opp.opportunity_id
    where t.subject like 'Returning interest%' 
      and t.opportunity_id is not null
      and t.end_date = timestamp('9999-12-31 00:00:00 UTC')
    group by 1, 2
),

last_action_for_riq as (
    select
        riq_task.task_id,
        riq_task.owner_id,
        date(riq_task.created_at) as task_date,
        riq_task.opportunity_id,
        riq_task.created_at as riq_created_datetime,
        riq_task.completed_at as riq_completed_datetime,
        case 
            when action_task.task_type = 'CORE_PKL_Call' then 'Appel' 
            when action_task.task_type = 'CORE_PKL_Email' or lower(action_task.subject) like '%sms sortant%' then 'SMS/Mail' 
        end as last_action_category
    from {{ ref('stg_data_edg__silver_sf_task') }} riq_task
    inner join {{ ref('stg_data_edg__silver_sf_task') }} action_task 
        on riq_task.opportunity_id = action_task.opportunity_id 
        and action_task.created_at > riq_task.created_at 
        and action_task.created_at < riq_task.completed_at
    where riq_task.subject = 'Returning interest qualification' 
      and riq_task.status in ('CORE_PKL_Completed', 'Completed') 
      and riq_task.end_date = timestamp('9999-12-31 00:00:00 UTC') 
      and action_task.end_date = timestamp('9999-12-31 00:00:00 UTC')
      and (action_task.task_type = 'CORE_PKL_Call' or action_task.task_type = 'CORE_PKL_Email' or lower(action_task.subject) like '%sms sortant%')
    qualify row_number() over(partition by riq_task.task_id order by action_task.created_at desc, action_task.task_id desc) = 1
),

riq_final_counts as (
    select
        owner_id,
        task_date,
        countif(last_action_category = 'Appel') as nb_riq_traite_avec_appel,
        countif(last_action_category = 'SMS/Mail') as nb_riq_traite_sans_appel,
        null as riq_reached,
        null as nb_tentatives
    from last_action_for_riq
    group by 1, 2
),

daily_link_activity as (
    select
        opp.owner_id,
        date(pl.created_at) as activity_date,
        count(distinct pl.payment_link_id) as nb_liens_paiement_envoyes,
        sum(pl.amount_to_fund) as montant_envoye
    from {{ ref('stg_data_edg__payment_link') }} pl
    join {{ ref('stg_data_edg__opportunity_perfco') }} opp on pl.opportunity_id = opp.opportunity_id
    where pl.end_date = timestamp('9999-12-31 00:00:00 UTC')
    group by 1, 2
),

funded_events as (
    select
        opportunity_id,
        date(created_at) as funding_date,
        funded_amount as montant_finance
    from {{ ref('stg_data_edg__payment_link') }}
    where status_code = 'funded' 
      and end_date = timestamp('9999-12-31 00:00:00 UTC')
),

opportunity_link_history as (
    select
        opportunity_id,
        count(distinct payment_link_id) as total_links_for_opp
    from {{ ref('stg_data_edg__payment_link') }}
    where opportunity_id in (select opportunity_id from funded_events)
    group by 1
),

outcome_kpis as (
    select
        opp.owner_id,
        date(opp.date_vente) as metric_date,
        sum(fe.montant_finance) as montant_finance,
        count(distinct fe.opportunity_id) as nb_dossiers_acceptes,
        avg(safe_divide(1, olh.total_links_for_opp)) as pct_accepte
    from funded_events fe
    join opportunity_link_history olh on fe.opportunity_id = olh.opportunity_id
    join {{ ref('stg_data_edg__opportunity_perfco') }} opp on fe.opportunity_id = opp.opportunity_id
    group by 1, 2
),

dates_par_cf as (
    select *, date as date_prod from {{ ref('stg_data_edg__dimensionnement_cf') }}
    cross join unnest(generate_date_array(date_trunc(parse_date('%Y-%m', replace(annee_mois,"/","-")), month), last_day(parse_date('%Y-%m', replace(annee_mois,"/","-"))), interval 1 day)) as date
    where extract(dayofweek from date) not in (1, 7)
),

dimensionnement as (
    select
        dpc.manco, dpc.business_unit, dpc.rdv, dpc.cf_salesforce as cf_dimensionnement, 
        replace(dpc.annee_mois,"/","-") as annee_mois, dpc.matricule_cf, dpc.nouveau_matricule_cf,
        worker.sid, dpc.mail_sf, dpc.mail_cico_faf, dpc.mail_assemblage_2, dpc.mail_assemblage_3, dpc.objectif, dpc.objectif_equipe,
        (select countif(extract(dayofweek from day) not in (1, 7)) from unnest(generate_date_array(date_trunc(parse_date('%Y/%m', annee_mois), month), if(extract(year from current_date()) = extract(year from parse_date('%Y/%m', annee_mois)) and extract(month from current_date()) = extract(month from parse_date('%Y/%m', annee_mois)), date_sub(current_date(), interval 1 day), last_day(parse_date('%Y/%m', annee_mois), month)))) as day) as jo_max_per_month,
        dpc.date_prod, worker.created_at as worker_creation_date
    from dates_par_cf dpc
    left join {{ ref('stg_data_edg__twilio_workers') }} worker on dpc.cf_salesforce = worker.full_name and date(worker.created_at) <= dpc.date_prod
    where dpc.annee_mois !='UNKNOWN' and dpc.manco !='UNKNOWN'
),

final as (
    select distinct
        dpc.date_prod,
        dpc.annee_mois,
        dpc.cf_dimensionnement as agent_name,
        dpc.sid as agent_id,
        concat(cast(dpc.date_prod as string), ' | ', dpc.cf_dimensionnement) as tab_cf_id,
        case when coalesce(tc.total_nombre_appel_entrant_sortant, 0) <= 5 then 1 else 0 end as flag_a_retirer,
        dpc.manco,
        dpc.business_unit,
        dpc.rdv,
        dpc.cf_dimensionnement,
        dpc.matricule_cf,
        dpc.nouveau_matricule_cf,
        dpc.mail_sf,
        dpc.mail_cico_faf,
        dpc.mail_assemblage_2,
        dpc.mail_assemblage_3,
        dpc.objectif,
        dpc.jo_max_per_month,
        dpc.objectif_equipe,
        coalesce(rt.nb_riq, 0) as nb_riq,
        coalesce(safe_divide(rt.nb_riq_actives, rt.nb_riq), 0) as pct_riq_actives,
        coalesce(safe_divide(rt.nb_riq_abandon, rt.nb_riq), 0) as pct_riq_abandon,
        coalesce(safe_divide(rt.nb_riq_traite, rt.nb_riq), 0) as pct_traite,
        coalesce(rfc.nb_riq_traite_avec_appel, 0) as nb_riq_traite_avec_appel,
        coalesce(rfc.nb_riq_traite_sans_appel, 0) as nb_riq_traite_sans_appel,
        coalesce(rfc.riq_reached, 0) as riq_reached,
        coalesce(rfc.nb_tentatives, 0) as nb_tentatives,
        coalesce(safe_divide(rfc.riq_reached, rt.nb_riq_traite), 0) as pct_riq_reached,
        coalesce(safe_divide(rt.nb_opp_converted_post_riq, rt.nb_riq), 0) as pct_conversion_post_riq,
        coalesce(dla.nb_liens_paiement_envoyes, 0) as nb_liens_paiement_envoyes,
        coalesce(dla.montant_envoye, 0) as montant_envoye,
        coalesce(okpi.montant_finance, 0) as montant_finance,
        coalesce(okpi.nb_dossiers_acceptes, 0) as nb_dossiers_acceptes,
        coalesce(okpi.pct_accepte, 0) as pct_accepte
    from dimensionnement dpc
    left join {{ ref('stg_data_edg__sf_user') }} u
      on (-- dpc.nouveau_matricule_cf = u.matricule or 
          dpc.mail_sf = u.email)
      and dpc.date_prod between date(u.start_date) and date(u.end_date)
    left join riq_tasks rt on u.user_id = rt.owner_id and dpc.date_prod = rt.task_date
    left join riq_final_counts rfc on u.user_id = rfc.owner_id and dpc.date_prod = rfc.task_date
    left join daily_link_activity dla on u.user_id = dla.owner_id and dpc.date_prod = dla.activity_date
    left join outcome_kpis okpi on u.user_id = okpi.owner_id and dpc.date_prod = okpi.metric_date
    left join total_calls_per_day tc on dpc.cf_dimensionnement = tc.agent_name and dpc.date_prod = tc.call_date
    where dpc.date_prod >= '2025-02-01'
    {% if is_incremental() %}
      and dpc.date_prod > (select max(date_prod) from {{ this }})
    {% endif %}
    qualify row_number() over (partition by agent_name, date_prod order by dpc.worker_creation_date desc) = 1
)

select * from final
