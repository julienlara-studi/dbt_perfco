{{
  config(
    materialized = 'table',
    partition_by = {'field': 'jour', 'data_type': 'date'},
    cluster_by = ['manager', 'assistant_commercial', 'event_type']
  )
}}

with taches_historiques as (
  select
    owner_id, 
    created_by_id, 
    opportunity_id, 
    completed_at, 
    created_at, 
    subject, 
    status, 
    task_type, 
    core_completed_by__c,
    core_task_result__c
  from {{ ref('stg_data_edg__silver_sf_task') }}
  where
    completed_at is not null or subject = 'Dossier complet contrôle ADV' or core_task_result__c = 'STUDI_Contrat_validé'
),

project_amount_by_division as (
  select
    project_id,
    insert_ecole,
    sum(safe_cast(total_amount as float64)) as montant_total_projet
  from {{ ref('stg_ssms_sales__contract') }}
  where
    (end_date_bq is null or end_date_bq = '')
    and project_id is not null and project_id != ''
  group by
    project_id,
    insert_ecole
),

opportunity as (
  select
    opp.opportunity_id,
    opp.studi_prm_project_id__c,
    opp.core_opp_tdivision__c,
    coalesce(prm_amount.montant_total_projet, 0) as montant_projet_prm
  from {{ ref('stg_data_edg__sf_opportunity') }} as opp
  left join project_amount_by_division as prm_amount
    on opp.studi_prm_project_id__c = prm_amount.project_id
    and lower(opp.core_opp_tdivision__c) = lower(prm_amount.insert_ecole)
  where opp.end_date = timestamp('9999-12-31 00:00:00+00:00')
),

ac_team as (
  select distinct 
    u.user_id, 
    initcap(t.collaborateur_trice) as name, 
    t.manager, 
    parse_date('%Y/%m', annee_mois) as activity_month 
  from {{ ref('stg_data_edg__dimensionnement_equipe_support') }} t
  inner join {{ ref('stg_data_edg__sf_user') }} u on t.mail_sf = u.email
),

opp_traitees as (
  select distinct
    date(t.completed_at) as jour,
    ac.name as assistant_commercial,
    ac.manager,
    t.opportunity_id,
    'Traitement' as event_type,
    0 as montant
  from taches_historiques as t
  inner join ac_team as ac 
    on t.core_completed_by__c = ac.user_id 
    and date_trunc(date(t.completed_at), month) = ac.activity_month
  where
    t.completed_at is not null
    and t.opportunity_id is not null
    and (
      t.subject like '%Relance pièces contractuelles%' or
      t.subject like '%Retour ADV à traiter%' or
      t.subject like '%Relancer pièces contractuelles%'
    )
),

opp_envoyees_adv as (
  select distinct
    date(t.created_at) as jour,
    ac_creator.name as assistant_commercial,
    ac_creator.manager,
    t.opportunity_id,
    'Envoi ADV' as event_type,
    opp.montant_projet_prm as montant
  from taches_historiques as t
  inner join ac_team as ac_creator 
    on t.created_by_id = ac_creator.user_id 
    and date_trunc(date(t.created_at), month) = ac_creator.activity_month
  left join opportunity as opp on t.opportunity_id = opp.opportunity_id
  where t.subject like 'Dossier complet contrôle ADV%' and t.opportunity_id is not null
),

opp_validees_adv as (
  select distinct
    date(t.created_at) as jour,
    ac_creator.name as assistant_commercial,
    ac_creator.manager,
    t.opportunity_id,
    'Validation ADV' as event_type,
    opp.montant_projet_prm as montant
  from taches_historiques as t
  inner join ac_team as ac_creator 
    on t.created_by_id = ac_creator.user_id 
    and date_trunc(date(t.created_at), month) = ac_creator.activity_month
  left join opportunity as opp on t.opportunity_id = opp.opportunity_id
  where t.subject like 'Dossier complet contrôle ADV%' and t.core_task_result__c = 'STUDI_Contrat_validé' and t.opportunity_id is not null
)

select * from opp_traitees
union all
select * from opp_envoyees_adv
union all
select * from opp_validees_adv
