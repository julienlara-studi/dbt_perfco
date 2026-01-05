{{
  config(
    materialized = 'table',
    partition_by = {'field': 'created_at', 'data_type': 'timestamp', 'granularity': 'day'},
    cluster_by = ['owner_name', 'stage_name']
  )
}}

with professional_situation_mapping as (
    select 'rsa' as raw_value, 'RSA' as translated_value union all
    select 'gerant', 'Gérant' union all 
    select 'no income', 'Sans Revenu'
    -- ... (add other mappings if needed)
),

latest_opportunity as (
    select *
    from {{ ref('stg_data_edg__sf_opportunity') }}
    where end_date = timestamp '9999-12-31 00:00:00+00:00'
),

latest_user as (
    select user_id, name 
    from {{ ref('stg_data_edg__sf_user') }}
    where end_date = timestamp '9999-12-31 00:00:00+00:00'
),

latest_account as (
    select *
    from {{ ref('stg_data_edg__sf_account') }}
    where end_date = timestamp '9999-12-31 00:00:00+00:00'
),

opportunity_owner_id_at_sale as (
    select
      latest.opportunity_id,
      -- Approximation of array_agg limit 1 logic
      hist.owner_id as owner_id_at_sale
    from latest_opportunity as latest
    join {{ ref('stg_data_edg__sf_opportunity') }} as hist
      on latest.opportunity_id = hist.opportunity_id
    where latest.studi_date_de_vente__c is not null
      and date(hist.start_date) <= latest.studi_date_de_vente__c
    qualify row_number() over (partition by latest.opportunity_id order by hist.start_date desc) = 1
),

latest_curriculum as (
    select curriculum_id, curriculum_name, last_modified_date
    from {{ ref('stg_data_edg__sf_curriculum_raw') }}
    qualify row_number() over (partition by curriculum_id order by last_modified_date desc) = 1
),

latest_abandon_date as (
    select 
        opportunity_id, 
        max(modification_date_time) as abandon_date_timestamp
    from {{ ref('stg_data_edg__substatushistory_raw') }}
    where sub_status in ('Prospect - Exit - Abandoned', 'Lead - Exit - Abandoned' /*... add others ...*/)
      and is_deleted = 'False'
    group by opportunity_id
),

active_dimension_status as (
    select *
    from {{ ref('stg_data_edg__dimensionnement_status_sf_raw') }}
    where sous_status is not null
    qualify row_number() over (partition by lower(sous_status) order by sous_status_2) = 1
),

-- ... (Call Data logic similar to original)

opportunity_extended_info as (
    select
      opp.*, 
      usr.name as owner_name,
      acc.core_gender__pc,
      acc.core_professional_situation__pc,
      -- ... other account fields
      cur.curriculum_name,
      lad.abandon_date_timestamp,
      dim.buckets as dim_buckets,
      date_diff(opp.studi_date_de_vente__c, acc.personbirthdate, year) as age_calc
      -- ... calculations
    from latest_opportunity as opp
    left join latest_user as usr on opp.owner_id = usr.user_id
    left join latest_account as acc on opp.account_id = acc.account_id
    left join latest_curriculum as cur on opp.core_opp_curriculum__c = cur.curriculum_id
    left join latest_abandon_date as lad on opp.opportunity_id = lad.opportunity_id
    left join active_dimension_status as dim on lower(opp.core_opp_sub_status__c) = lower(dim.sous_status)
    -- ... more joins
)

select * from opportunity_extended_info
