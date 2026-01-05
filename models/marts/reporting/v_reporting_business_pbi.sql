{{
  config(
    materialized = 'view'
  )
}}

with automate_dataraw as (
    select
        nid as id_fact_contract,
        initcap(field_cc_school) as ecole,
        field_cc_type as nature_contrat,
        date(created) as date_creation_dossier,
        -- ... map all fields from the view
        field_cc_primary_status as statut,
        field_cc_secondary_status as sous_statut
        -- ...
    from {{ ref('stg_ssms_automate__api_export') }} as t
    where
      -- Filter logic from existing view
      ((
        field_cc_cf_signature >= '2023-09-01'
        -- ...
      )
      or
      (
        field_cc_cf_signature is null 
        -- ...
      ))
      and end_date_bq is null
      and nid != 16565
),

automate_dataprep1 as (
    select * from automate_dataraw
    -- Transformations
)

select * from automate_dataprep1
-- union all with archived (ref stg_suivi_assiduite__fusion_compta)
-- assuming fusion_compta is the archived source
union all
select 
    cast(null as numeric) as id_fact_contract,
    ecole,
    nature_du_contrat as nature_contrat,
    -- ... map columns to match automate_dataprep1
    null as date_creation_dossier,
    null as statut,
    null as sous_statut
    -- ...
from {{ ref('stg_suivi_assiduite__fusion_compta') }}
