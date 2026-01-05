with source as (
    select * from {{ source('data_edg', 'silver_twilio_workers') }}
),

renamed as (
    select
        sid,
        full_name,
        CreatedDate as created_at
    from source
)

select * from renamed
