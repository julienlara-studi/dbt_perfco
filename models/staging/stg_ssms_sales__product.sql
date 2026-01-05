with source as (
    select * from {{ source('ssms_sales', 'dbo_Product') }}
),

renamed as (
    select
        ProductID as product_id,
        Name as name,
        insert_ecole,
        end_date_bq
    from source
)

select * from renamed
