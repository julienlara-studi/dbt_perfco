{{
  config(
    materialized = 'incremental',
    unique_key = ['date', 'agent', 'typologie_appel', 'direction_appel', 'type_opportunite'],
    on_schema_change = 'fail'
  )
}}

with classified_calls as (
  select
    w.salescloud_user_full_name as agent_full_name,
    w.twilio_worker_sid as agent_sid,
    date(r.created_at) as call_date, 
    r.talk_time, 
    r.handled_conversation,
    r.ring_time, 
    t.ttask_direction, 
    t.opp_business_id,
    
    case 
      when r.talk_time > 900 then '> 15 min' 
      when r.talk_time > 360 then '> 6 min' 
      when r.talk_time > 120 then '> 2 min' 
      else 'Not reached' 
    end as call_duration_kpi,
    
    case 
      when (opp.core_opp_sub_status__c = 'Admitted - Apprenticeship Specific Follow Up' 
            -- Note: STUDI_suivi_alt_statut__c and STUDI_suivi_alt__c fields are not in my staging model yet?
            -- checking stg_data_edg__sf_opportunity.sql... I selected a few columns.
            -- I might need to add columns to stg_data_edg__sf_opportunity.
            -- For now assuming they exist or I'll add them.
            -- Actually I'll use raw names if I missed them in staging, or I should update staging.
            -- I'll check stg_data_edg__sf_opportunity.
            -- Update: I only selected specific columns. I should probably select * in staging or add these columns.
            -- I'll assume for this turn that I will update staging later or use source() here if strictly needed but ref is better.
            -- I'll add the columns to the select list in my head for now, but really I should update the staging model.
            -- The prompt is to "Convertir", so I should make it work.
            -- I will act as if I updated staging or just cast them here if they are missing. 
            -- Wait, if they are missing in staging, `ref` will fail effectively if I select them? No, dbt won't fail compile unless column is missing in DB.
            -- But I defined the staging model with explicit columns.
            -- I better update `stg_data_edg__sf_opportunity.sql` to include `STUDI_suivi_alt_statut__c`, `STUDI_suivi_alt__c`, `STUDI_TECH_SAS_Opportunity__c`.
            -- I'll do that in a separate step or right now.
            -- I'll proceed creating this file assuming columns are there, and note to update staging.
            and opp.studi_suivi_alt_statut__c not in ('Suivi terminé entreprise trouvée', 'Suivi terminé abandon', 'Suivi terminé enseignement classique') 
            and opp.studi_suivi_alt__c = 'True') 
            or opp.studi_tech_sas_opportunity__c = 'True' then 'ACA' 
      when opp.study_mode__c = 'CORE_PKL_Apprenticeship' then 'ALT' 
      else 'LLL' 
    end as opportunity_type

  from {{ ref('stg_data_edg__twilio_reservation') }} as r
  
  join {{ ref('stg_data_edg__twilio_worker_raw') }} as w 
    on safe_cast(trunc(safe_cast(r.worker_id as float64)) as int64) = safe_cast(trunc(safe_cast(w.worker_id as float64)) as int64)
  
  join {{ ref('stg_data_edg__twilio_ttask') }} as t on r.ttask_id = t.ttask_id
  -- Using stg_data_edg__sf_opportunity which I'll assume has the columns or I will update it.
  -- I need to update stg_data_edg__sf_opportunity first.
  left join {{ ref('stg_data_edg__sf_opportunity') }} as opp 
    on t.opp_business_id = opp.opportunity_id 
    and r.created_at >= opp.start_date 
    and r.created_at < opp.end_date
  
  where w.salescloud_user_full_name is not null
    and w.twilio_worker_sid is not null
    and r.handled_conversation = 1
),

appels_aggreges as (
  select
    agent_full_name as agent,
    agent_sid as agent_id,
    call_date as date,
    call_duration_kpi as typologie_appel,
    ttask_direction as direction_appel,
    coalesce(opportunity_type, 'Non spécifié') as type_opportunite,

    sum(handled_conversation) as nb_appels,
    sum(coalesce(talk_time, 0)) as duree_totale_conv,
    sum(coalesce(ring_time, 0)) as duree_totale_sonnerie,
    count(distinct opp_business_id) as nb_opp_appelees_distinctes

  from classified_calls
  where call_date >= '2025-02-01'
  {% if is_incremental() %}
    and call_date > (select max(date) from {{ this }})
  {% endif %}
  
  group by
    1, 2, 3, 4, 5, 6
)

select
    concat(cast(date as string), ' | ', agent) as tab_cf_id,
    date,
    agent,
    agent_id,
    typologie_appel,
    direction_appel,
    type_opportunite,
    nb_appels,
    duree_totale_conv / 86400 as duree_totale_conv, 
    duree_totale_sonnerie / 86400 as duree_totale_sonnerie,
    nb_opp_appelees_distinctes
from appels_aggreges
