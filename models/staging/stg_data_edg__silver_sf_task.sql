with source as (
    select * from {{ source('data_edg', 'silver_sf_task') }}
),

renamed as (
    select
        Id as task_id,
        OwnerId as owner_id,
        CreatedDate as created_at,
        CompletedDateTime as completed_at,
        Subject as subject,
        Status as status,
        Type as task_type,
        CORE_Opportunity_Origin__c as opportunity_id,
        end_date,
        start_date,
        CORE_Completed_by__c as core_completed_by__c,
        Core_Task_Result__c as core_task_result__c,
        CreatedById as created_by_id,
        CORE_TECH_CallTaskType__c as core_tech_call_task_type__c
    from source
)

select * from renamed
