with source as (
    select * from {{ source('data_edg', 'silver_twilio_reservation') }}
),

renamed as (
    select
        worker_id,
        CreatedDate as created_at,
        talk_time,
        handled_conversation,
        ttask_id,
        ring_time
    from source
)

select * from renamed
