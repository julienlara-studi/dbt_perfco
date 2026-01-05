with source as (
    select * from {{ source('ssms_sales', 'dbo_Project') }}
),

renamed as (
    select
        ProjectID as project_id,
        CashExcludingTaxes as cash_excluding_taxes,
        insert_ecole,
        end_date_bq
    from source
)

select * from renamed
