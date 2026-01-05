with source as (
    select * from {{ source('ssms_sales', 'dbo_ProductCollection') }}
),

renamed as (
    select
        ProductCollectionID as product_collection_id,
        ParentProductID as parent_product_id,
        insert_ecole,
        end_date_bq
    from source
)

select * from renamed
