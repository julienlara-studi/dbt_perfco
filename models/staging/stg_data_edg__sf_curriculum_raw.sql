with source as (
    select * from {{ source('data_edg', 'sf_curriculum_raw') }}
),

renamed as (
    select
        Id as curriculum_id,
        Name as curriculum_name,
        LastModifiedDate as last_modified_date
    from source
)

select * from renamed
