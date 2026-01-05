with source as (
    select * from {{ source('ssms_sales', 'dbo_BillingMode') }}
),

renamed as (
    select
        BillingModeID as billing_mode_id,
        Name as name,
        insert_ecole,
        end_date_bq
    from source
)

select * from renamed
