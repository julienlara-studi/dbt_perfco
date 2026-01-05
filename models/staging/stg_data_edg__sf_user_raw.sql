with source as (
    select * from {{ source('data_edg', 'sf_user_raw') }}
),

renamed as (
    select
        id as user_id,
        Email as email
    from source
)

select * from renamed
