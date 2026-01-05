with source as (
    select * from {{ source('data_edg', 'silver_sf_opportunity') }}
),

renamed as (
    select
        Id as opportunity_id,
        OwnerId as owner_id,
        Name as name,
        AccountId as account_id,
        StageName as stage_name,
        start_date,
        end_date,
        CreatedDate as created_at,
        
        -- Core Fields
        CORE_Last_substatus_modification__c as core_last_substatus_modification__c,
        CORE_OPP_TDivision__c as core_opp_tdivision__c,
        CORE_OPP_Sub_Status__c as core_opp_sub_status__c,
        CORE_OPP_Loss_Reason__c as core_opp_loss_reason__c,
        CORE_OPP_Additional_Loss_Reason__c as core_opp_additional_loss_reason__c,
        CORE_Reach_Date__c as core_reach_date__c,
        CORE_TECH_CreatedbyAPI__c as core_tech_createdbyapi__c,
        CORE_Origin_Sales__c as core_origin_sales__c,
        CORE_Campaign_Medium__c as core_campaign_medium__c,
        CORE_Campaign_Source__c as core_campaign_source__c,
        CORE_Last_inbound_contact_date__c as core_last_inbound_contact_date__c,
        CORE_Opp_Curriculum__c as core_opp_curriculum__c,
        First_Assignation_date__c as first_assignation_date__c,
        
        -- Studi Fields
        STUDI_type_de_financement__c as studi_type_de_financement__c,
        STUDI_PRM_Project_ID__c as studi_prm_project_id__c,
        STUDI_Contract_Duration__c as studi_contract_duration__c,
        STUDI_suivi_alt_statut__c as studi_suivi_alt_statut__c,
        STUDI_suivi_alt__c as studi_suivi_alt__c,
        STUDI_TECH_SAS_Opportunity__c as studi_tech_sas_opportunity__c,
        STUDI_Date_de_vente__c as studi_date_de_vente__c,
        STUDI_NoPhone__c as studi_nophone__c,
        Study_mode__c as study_mode__c,
        
        -- flag_booking
    from source
)

select * from renamed
