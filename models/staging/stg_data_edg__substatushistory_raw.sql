with source as (
    select * from {{ source('data_edg', 'sf_substatushistory_raw') }}
),

renamed as (
    select
        CORE_Opportunity__c as opportunity_id,
        CORE_Sub_status__c as sub_status,
        CORE_Modification_Sub_status_Date_time__c as modification_date_time,
        IsDeleted as is_deleted
    from source
)

select * from renamed
