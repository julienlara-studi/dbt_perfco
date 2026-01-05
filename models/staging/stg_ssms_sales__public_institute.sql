with source as (
    select * from {{ source('ssms_sales', 'dbo_PublicInstitute') }}
),

renamed as (
    select
        PublicInstituteID as public_institute_id,
        Name as name,
        insert_ecole,
        end_date_bq
    from source
)

select * from renamed
