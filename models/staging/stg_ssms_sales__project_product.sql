with source as (
    select * from {{ source('ssms_sales', 'dbo_ProjectProduct') }}
),

renamed as (
    select
        ProjectID as project_id,
        ProductCollectionID as product_collection_id,
        ContractID as contract_id,
        insert_ecole,
        IsFree as is_free,
        end_date_bq
    from source
)

select * from renamed
