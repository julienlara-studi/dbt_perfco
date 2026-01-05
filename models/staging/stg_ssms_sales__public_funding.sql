with source as (
    select * from {{ source('ssms_sales', 'dbo_PublicFunding') }}
),

renamed as (
    select
        ActorID as actor_id,
        PublicInstituteID as public_institute_id,
        insert_ecole,
        end_date_bq
    from source
)

select * from renamed
