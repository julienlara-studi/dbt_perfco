with source as (
    select * from {{ source('data_edg', 'ds_twilio_worker_raw') }}
),

renamed as (
    select
        worker_id,
        twilio_worker_sid,
        salescloud_user_full_name
    from source
)

select * from renamed
