with source as (
    select * from {{ source('ssms_sales', 'dbo_BillingType') }}
),

renamed as (
    select
        BillingTypeID as billing_type_id,
        Name as name,
        insert_ecole,
        end_date_bq
    from source
)

select * from renamed
