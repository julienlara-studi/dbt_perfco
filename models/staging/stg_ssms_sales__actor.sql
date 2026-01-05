with source as (
    select * from {{ source('ssms_sales', 'dbo_Actor') }}
),

renamed as (
    select
        ActorID as actor_id,
        ProjectID as project_id,
        insert_ecole,
        end_date_bq
    from source
)

select * from renamed
