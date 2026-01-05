{{
  config(
    materialized = 'table',
    cluster_by = ['salesforce_opportunity_id', 'type_de_financement_calcule']
  )
}}

with contracts as (
    select * from {{ ref('int_sales__contracts_with_opps') }}
),

funding as (
    select * from {{ ref('int_finance__funding_enriched') }}
),

project_product_link as (
    select * from {{ ref('int_sales__project_to_product') }}
),

smartsheet as (
    select * from {{ ref('int_products__smartsheet_enriched') }}
),

opportunities as (
    select * from {{ ref('stg_data_edg__opportunity_perfco') }}
),

contract_categories as (
    select * from {{ ref('stg_ssms_sales__contract_category') }}
    where end_date_bq = ''
),

joined as (
    select
        c.salesforce_opportunity_id,
        opp.flag_booking as tab_cf_id_booking, 
        c.project_id as prm_project_id,
        c.insert_ecole as prm_contract_insert_ecole,
        c.contract_id as prm_contract_id,
        safe_cast(c.total_amount as float64) as prm_contract_total_amount,
        safe_cast(null as float64) as prm_contract_cash_excluding_taxes,
        safe_cast(c.discount_ratio as float64) as prm_contract_discount_ratio,
        c.payment_method as prm_contract_payment_method,
        c.contract_category_id as prm_contract_contract_category_id,
        c.contract_duration as prm_opp_contract_duration,
        c.flag_booking as prm_opp_flag_booking,
        safe_divide(safe_cast(c.total_amount as float64), c.total_booking_amount_per_opp) as contribution_booking,
        c.contract_category_name as prm_contract_category_name,
        c.contract_category_code as prm_contract_category_code,
        f.billing_type_id as prm_funding_billing_type_id,
        f.billing_type_name as prm_billing_type_name,
        f.billing_mode_id as prm_funding_billing_mode_id,
        f.billing_mode_name as prm_billing_mode_name,
        safe_cast(f.monthly_amount as float64) as prm_funding_monthly_amount,
        safe_cast(f.monthly_payments_number as int64) as prm_funding_monthly_payments_number,
        f.is_down_payment as prm_funding_is_down_payment,
        f.public_institute_name as prm_public_institute_name,
        f.public_institute_id as prm_public_institute_id,
        s.parcours,
        s.type_certification,
        s.certificateur,
        s.filiere,
        s.niveau_sortie,
        s.type_inscription,
        s.statut_commercialisation,
        s.filiere_lex,
        CASE
            WHEN LOWER(c.contract_category_name) = 'cpf public' THEN 'CPF Public'
            WHEN LOWER(c.contract_category_name) IN ('plan de développement des compétences (pdc)', 'aif (de)') AND LOWER(TRIM(f.public_institute_name)) IN ('atlas', 'opco entreprises de proximité', "akto (opco des services à forte intensité de main d'oeuvre)", 'opca', 'opco', 'opcommerce', 'afdas', 'opco mobilités', 'opco 2i (opco interindustriel)', 'OPCAIM', 'ocapiat', 'opco cohésion sociale', 'opco de la construction','constructys', 'opco santé', 'anfh') THEN 'PDC OPCO'
            WHEN LOWER(c.contract_category_name) = 'plan de développement des compétences (pdc)' AND (LOWER(TRIM(f.public_institute_name)) = 'collectivités' OR LOWER(TRIM(f.billing_type_name)) = 'financement entreprise') THEN 'PDC Entreprise'
            WHEN LOWER(c.contract_category_name) IN ('contrat de sécurisation professionnelle (csp)', 'contrat de reclassement') AND (LOWER(TRIM(f.public_institute_name)) IN ('atlas', 'opco entreprises de proximité', "akto (opco des services à forte intensité de main d'oeuvre)", 'opca', 'opco', 'opcommerce', 'afdas', 'opco mobilités', 'opco 2i (opco interindustriel)', 'OPCAIM', 'ocapiat', 'opco cohésion sociale', 'opco de la construction','constructys', 'opco santé', 'anfh', 'collectivités') OR LOWER(TRIM(f.billing_type_name)) IN ('financement individuel', 'financement entreprise')) THEN 'Reclassement'
            WHEN LOWER(c.contract_category_name) = 'cpf de transition' THEN 'CPF Transition'
            WHEN LOWER(c.contract_category_name) IN ('apprentissage', 'sas apprentissage', "sas vers l'alternance", 'contrat de professionnalisation', 'apprentissage 39h') THEN 'Alternance'
            WHEN LOWER(c.contract_category_name) = 'cpf (autonome)' AND (LOWER(TRIM(f.public_institute_name)) IN ('caisse des dépôts', 'caisse des dépôts + particulier', 'caisse des dépôts + pôle emploi', 'caisse des dépôts + entreprise', 'caisse des dépôts + opco') OR f.public_institute_name IS NULL) THEN 'CPF'
            WHEN LOWER(c.contract_category_name) = 'ao france travail (ex pôle emploi)' AND LOWER(TRIM(f.public_institute_name)) = 'france travail' THEN 'AO PE'
            WHEN LOWER(c.contract_category_name) = 'ao france travail' AND LOWER(TRIM(f.public_institute_name)) IN('france travail', 'collectivités') THEN 'AO FT'
            WHEN LOWER(c.contract_category_name) = 'aif (de)' AND LOWER(TRIM(f.public_institute_name)) IN ('france travail', 'pôle emploi - région') THEN 'AIF'
            WHEN LOWER(c.contract_category_name) = 'contrat de sécurisation professionnelle (csp)' AND LOWER(TRIM(f.public_institute_name)) IN ('france travail', 'pôle emploi - région') THEN 'CSP Pole EmploI'
            WHEN LOWER(c.contract_category_name) = 'contrat individuel' AND f.public_institute_name IS NULL THEN 'Autofinancement'
            WHEN LOWER(c.contract_category_name) = 'ao idf' THEN 'AO IDF'
            WHEN LOWER(c.contract_category_name) = 'prf idf' THEN 'PRF IDF'
            WHEN LOWER(c.contract_category_name) IN ('aire2', 'air') THEN 'Aide Individuelle Région'
            WHEN LOWER(c.contract_category_name) = 'aif (de)' AND LOWER(TRIM(f.public_institute_name)) = 'collectivités' THEN 'AIF-Région'
            WHEN LOWER(c.contract_category_name) IN ('partenaire', 'alternance partenaire') AND LOWER(TRIM(f.public_institute_name)) = 'entreprise' THEN 'Partenaires'
            WHEN LOWER(c.contract_category_name) = 'cpf (autonome)' AND LOWER(TRIM(f.public_institute_name)) = 'entreprise' THEN 'Cofinancement CPF Entreprise'
            WHEN LOWER(c.contract_category_name) = 'cpf (autonome)' AND LOWER(TRIM(f.public_institute_name)) IN ('afdas', "akto (opco des services à forte intensité de main d'oeuvre)", 'atlas', 'fongecif', 'ocapiat', 'opco', 'opco 2i (opco interindustriel)', 'OPCAIM', 'opco cohésion sociale', 'opco de la construction', 'constructys', 'opco entreprises de proximité', 'opco mobilités', 'opco santé', 'opcommerce') THEN 'Cofinancement CPF OPCO'
            WHEN (LOWER(c.contract_category_name) = 'cpf (autonome)' AND (LOWER(TRIM(f.public_institute_name)) IN ('particulier', 'france travail', 'collectivités', 'offert'))) OR (LOWER(c.contract_category_name) = 'plan de développement des compétences (pdc)' AND (LOWER(TRIM(f.public_institute_name)) IN ('collectivités', 'particulier', 'fongecif', 'association transition pro', 'offert') OR f.public_institute_name IS NULL)) OR LOWER(TRIM(f.public_institute_name)) IN ('agefiph', 'agefice', 'entreprise - opca', 'cabinet - opca', 'apcma') OR LOWER(c.contract_category_name) IN ('cif', 'fne - chômage', 'proa') THEN 'Autres dispositifs'
            ELSE 'Pas de type de financement'
        END AS type_de_financement_calcule
        
    from contracts c
    left join funding f on c.contract_id = f.contract_id and c.insert_ecole = f.insert_ecole
    left join project_product_link p_link on c.contract_id = p_link.contract_id and c.insert_ecole = p_link.insert_ecole
    left join smartsheet s on safe_cast(p_link.product_id as int64) = s.product_id and p_link.insert_ecole = s.insert_ecole
        and lower(trim(s.statut_commercialisation)) is not null
        and lower(trim(s.type_certification)) != 'pas de certification'
    left join opportunities opp on c.salesforce_opportunity_id = opp.opportunity_id
)

select * from joined
qualify row_number() over (partition by salesforce_opportunity_id, prm_contract_id, prm_contract_insert_ecole order by prm_contract_id) = 1
