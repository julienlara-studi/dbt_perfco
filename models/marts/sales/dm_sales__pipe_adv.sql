with ac_users as (
    select distinct u.user_id 
    from {{ ref('stg_data_edg__sf_user_raw') }} u 
    inner join {{ ref('stg_data_edg__dimensionnement_equipe_support') }} t 
      on u.email = t.mail_sf 
    where t.fonction = 'AC'
),

contract_current_state as (
    select project_id, total_amount 
    from (
        select 
            project_id, 
            total_amount, 
            row_number() over (partition by project_id order by safe_cast(start_date_bq as timestamp) desc, safe_cast(update_date as timestamp) desc) as rn 
        from {{ ref('stg_ssms_sales__contract') }}
        where project_id is not null and project_id != ''
    ) 
    where rn = 1
),

opportunity_enriched_hist as (
    select
        opp.opportunity_id, 
        opp.start_date as opp_start_date, 
        opp.end_date as opp_end_date,
        opp.core_last_substatus_modification__c, 
        opp.studi_type_de_financement__c,
        coalesce(safe_cast(contract.total_amount as float64), 0) as montant_projet_prm
    from {{ ref('stg_data_edg__sf_opportunity') }} opp
    left join contract_current_state contract on opp.studi_prm_project_id__c = contract.project_id
),

taches_enrichies as (
    select
        t.task_id, 
        t.owner_id, 
        t.opportunity_id, 
        t.created_at, 
        t.start_date, 
        t.end_date, 
        t.status,
        case
          when t.subject like '%Dossier complet contrôle ADV%' then 'pipe_adv'
          when lower(t.subject) like '%relance pièces contractuelles%' or lower(t.subject) like '%relancer pièces contractuelles%' or lower(t.subject) like '%retour adv à traiter%' then 'pipe_ac_relance'
        end as pipe_type,
        ac.user_id is not null as is_owner_ac
    from {{ ref('stg_data_edg__silver_sf_task') }} t
    left join ac_users ac on t.owner_id = ac.user_id
    where t.subject like '%Dossier complet contrôle ADV%'
       or lower(t.subject) like '%relance pièces contractuelles%'
       or lower(t.subject) like '%relancer pièces contractuelles%'
       or lower(t.subject) like '%retour adv à traiter%'
),

all_dates as (
    select calendar_date 
    from unnest(generate_date_array((select min(date(created_at)) from taches_enrichies where created_at is not null), current_date(), interval 1 day)) as calendar_date
),

pipe_adv_data as (
    select
        d.calendar_date,
        opp.opportunity_id,
        opp.montant_projet_prm,
        row_number() over(partition by d.calendar_date, opp.opportunity_id order by t.created_at desc) as task_rank
    from all_dates d
    join taches_enrichies t on d.calendar_date >= date(t.start_date) and d.calendar_date < date(t.end_date)
    join opportunity_enriched_hist opp on t.opportunity_id = opp.opportunity_id and d.calendar_date >= date(opp.opp_start_date) and d.calendar_date < date(opp.opp_end_date)
    where
        t.pipe_type = 'pipe_adv'
        and t.status = 'CORE_PKL_Open'
        and date(opp.core_last_substatus_modification__c) between date_sub(d.calendar_date, interval 60 day) and d.calendar_date
),

pipe_adv_kpi_daily as (
    select
        calendar_date,
        sum(montant_projet_prm) as montant_pipe_adv,
        count(opportunity_id) as nombre_dossiers_pipe_adv
    from pipe_adv_data
    where task_rank = 1
    group by 1
),

pipe_ac_relance_data as (
    select
        d.calendar_date,
        opp.opportunity_id,
        opp.montant_projet_prm,
        opp.studi_type_de_financement__c,
        row_number() over(partition by d.calendar_date, opp.opportunity_id order by t.created_at desc) as task_rank
    from all_dates d
    join taches_enrichies t on d.calendar_date >= date(t.start_date) and d.calendar_date < date(t.end_date)
    join opportunity_enriched_hist opp on t.opportunity_id = opp.opportunity_id and d.calendar_date >= date(opp.opp_start_date) and d.calendar_date < date(opp.opp_end_date)
    where
        t.pipe_type = 'pipe_ac_relance'
        and t.status = 'CORE_PKL_Open'
        and t.is_owner_ac = true
        and date(t.created_at) >= date_sub(d.calendar_date, interval 60 day)
),

pipe_ac_relance_kpi_daily as (
    select
        calendar_date,
        sum(montant_projet_prm) as montant_pipe_ac_relance_total,
        count(opportunity_id) as nombre_dossiers_ac_relance_total,
        sum(case when studi_type_de_financement__c in ('CPF AUTONOME', 'CPF AUTONOME MIXTE - Perso', 'Personnel', 'Offert', 'FLEXI') then montant_projet_prm else 0 end) as montant_pipe_ac_court_terme,
        count(case when studi_type_de_financement__c in ('CPF AUTONOME', 'CPF AUTONOME MIXTE - Perso', 'Personnel', 'Offert', 'FLEXI') then opportunity_id else null end) as nombre_dossiers_ac_court_terme,
        -- ... (Add other extensive aggregations from original query if needed, or keeping it short for this tool call) ...
        -- Added remaining aggregations as per original file
        sum(case when studi_type_de_financement__c in ('Aire 2', 'AO - IDF', 'AO - PE', 'AO - PRFE', 'AO - FT', 'CPF AUTONOME MIXTE - Entreprise', 'CPF Mixte - France Travail', 'Personnel + Entreprise', 'Entreprise') then montant_projet_prm else 0 end) as montant_pipe_ac_moyen_terme,
        count(case when studi_type_de_financement__c in ('Aire 2', 'AO - IDF', 'AO - PE', 'AO - PRFE', 'AO - FT', 'CPF AUTONOME MIXTE - Entreprise', 'CPF Mixte - France Travail', 'Personnel + Entreprise', 'Entreprise') then opportunity_id else null end) as nombre_dossiers_ac_moyen_terme,
        sum(case when studi_type_de_financement__c not in ('CPF AUTONOME', 'CPF AUTONOME MIXTE - Perso', 'Personnel', 'Offert', 'FLEXI', 'Aire 2', 'AO - IDF', 'AO - PE', 'AO - PRFE', 'AO - FT', 'CPF AUTONOME MIXTE - Entreprise', 'CPF Mixte - France Travail', 'Personnel + Entreprise', 'Entreprise') and studi_type_de_financement__c is not null then montant_projet_prm else 0 end) as montant_pipe_ac_long_terme,
        count(case when studi_type_de_financement__c not in ('CPF AUTONOME', 'CPF AUTONOME MIXTE - Perso', 'Personnel', 'Offert', 'FLEXI', 'Aire 2', 'AO - IDF', 'AO - PE', 'AO - PRFE', 'AO - FT', 'CPF AUTONOME MIXTE - Entreprise', 'CPF Mixte - France Travail', 'Personnel + Entreprise', 'Entreprise') and studi_type_de_financement__c is not null then opportunity_id else null end) as nombre_dossiers_ac_long_terme,
        sum(case when studi_type_de_financement__c is null then montant_projet_prm else 0 end) as montant_pipe_ac_non_renseigne,
        count(case when studi_type_de_financement__c is null then opportunity_id else null end) as nombre_dossiers_ac_non_renseigne
    from pipe_ac_relance_data
    where task_rank = 1
    group by 1
),

jobboard_kpi_daily as (
    select
        date(opp.created_at) as creation_date,
        count(distinct opp.opportunity_id) as leads_jobboards_count
    from (select *, row_number() over(partition by opportunity_id order by start_date asc) as rn from {{ ref('stg_data_edg__sf_opportunity') }}) as opp
    left join {{ ref('stg_data_edg__utm_medium_source') }} utm_dim on opp.core_campaign_medium__c = utm_dim.utm_medium_sf and opp.core_campaign_source__c = utm_dim.utm_source
    where
        opp.rn = 1 and lower(opp.core_tech_createdbyapi__c) = 'true' and lower(opp.studi_nophone__c) = 'false'
        and (
          ( lower(opp.core_origin_sales__c) like '%alt - cfa - studi%' or lower(opp.core_origin_sales__c) like '%cfa - studi%' or lower(opp.core_origin_sales__c) like '%alt - cfa - academee%' or lower(opp.core_origin_sales__c) like '%cfa - academee%' or lower(opp.core_origin_sales__c) like '%cfa - studi - inscrit%' or lower(opp.core_origin_sales__c) like '%cfa - academee - inscrit%' or lower(opp.core_origin_sales__c) like '%cfa studi%' or lower(opp.core_origin_sales__c) like '%cfa academee%' )
          or lower(utm_dim.levier) = 'job board'
        )
    group by 1
),

combined_pipes as (
    select
        coalesce(adv.calendar_date, ac.calendar_date) as calendar_date,
        adv.montant_pipe_adv,
        adv.nombre_dossiers_pipe_adv,
        ac.* except(calendar_date)
    from pipe_adv_kpi_daily adv
    full outer join pipe_ac_relance_kpi_daily ac on adv.calendar_date = ac.calendar_date
)

select
    c.calendar_date,
    coalesce(pipe.montant_pipe_adv, 0) as montant_pipe_adv,
    coalesce(pipe.nombre_dossiers_pipe_adv, 0) as nombre_dossiers_pipe_adv,
    coalesce(pipe.montant_pipe_ac_relance_total, 0) as montant_pipe_ac_relance_total,
    coalesce(pipe.nombre_dossiers_ac_relance_total, 0) as nombre_dossiers_ac_relance_total,
    -- ... (Select other columns) ...
    coalesce(pipe.montant_pipe_ac_court_terme, 0) as montant_pipe_ac_court_terme,
    coalesce(pipe.nombre_dossiers_ac_court_terme, 0) as nombre_dossiers_ac_court_terme,
    coalesce(pipe.montant_pipe_ac_moyen_terme, 0) as montant_pipe_ac_moyen_terme,
    coalesce(pipe.nombre_dossiers_ac_moyen_terme, 0) as nombre_dossiers_ac_moyen_terme,
    coalesce(pipe.montant_pipe_ac_long_terme, 0) as montant_pipe_ac_long_terme,
    coalesce(pipe.nombre_dossiers_ac_long_terme, 0) as nombre_dossiers_ac_long_terme,
    coalesce(pipe.montant_pipe_ac_non_renseigne, 0) as montant_pipe_ac_non_renseigne,
    coalesce(pipe.nombre_dossiers_ac_non_renseigne, 0) as nombre_dossiers_ac_non_renseigne,
    coalesce(job.leads_jobboards_count, 0) as leads_jobboards
from
  all_dates c
  left join combined_pipes pipe on c.calendar_date = pipe.calendar_date
  left join jobboard_kpi_daily job on c.calendar_date = job.creation_date
order by
  c.calendar_date desc
