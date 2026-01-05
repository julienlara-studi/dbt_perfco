with source as (
    select * from {{ source('data_edg', 'v_opportunity_perfco') }}
),

renamed as (
    select
        Id as opportunity_id,
        dim_sales_status,
        STUDI_Date_de_vente__c as date_vente,
        OwnerId as owner_id,
        -- ExpectedRevenue as expected_revenue,
        stageName as stage_name,
        createdDate as created_at,
        -- CORE_Opportunity_Origin__c,
        flag_booking,
        STUDI_PRM_Project_ID__c,
        CORE_OPP_TDivision__c,
        STUDI_Contract_Duration__c,
        CORE_Last_substatus_modification__c,
        STUDI_type_de_financement__c,
        CORE_Campaign_Medium__c,
        CORE_Campaign_Source__c,
        CORE_TECH_CreatedbyAPI__c,
        STUDI_NoPhone__c,
        CORE_Origin_Sales__c
    from source
)

select * from renamed
