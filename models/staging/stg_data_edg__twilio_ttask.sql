with source as (
    select * from {{ source('data_edg', 'silver_twilio_ttask') }}
),

renamed as (
    select
        ttask_id,
        ttask_direction,
        OPP_Business_Id as opp_business_id
    from source
)

select * from renamed
