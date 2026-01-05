with source as (
    select * from {{ source('ssms_sales', 'dbo_ContractCategory') }}
),

renamed as (
    select
        ContractCategoryID as contract_category_id,
        Name as name,
        Code as code,
        insert_ecole,
        end_date_bq
    from source
)

select * from renamed
