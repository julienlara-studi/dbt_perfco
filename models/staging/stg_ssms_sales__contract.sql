with source as (
    select * from {{ source('ssms_sales', 'dbo_Contract') }}
),

renamed as (
    select
        ContractID as contract_id,
        ProjectID as project_id,
        insert_ecole,
        ContractCategoryID as contract_category_id,
        TotalAmount as total_amount,
        DiscountRatio as discount_ratio,
        PaymentMethod as payment_method,
        -- CashExcludingTaxes as cash_excluding_taxes,
        start_date_bq,
        UpdateDate as update_date,
        end_date_bq
    from source
)

select * from renamed
