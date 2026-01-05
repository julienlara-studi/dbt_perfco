with source as (
    select * from {{ source('data_edg', 'silver_sf_user') }}
),

renamed as (
    select
        Id as user_id,
        Name as name,
        Email as email,
        CORE_FLEX_Twilio_SID__c as twilio_sid,
        start_date,
        end_date
    from source
)

select * from renamed
