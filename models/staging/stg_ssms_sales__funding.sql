with source as (
    select * from {{ source('ssms_sales', 'dbo_Funding') }}
),

renamed as (
    select
        ContractID as contract_id,
        insert_ecole,
        BillingTypeID as billing_type_id,
        BillingModeID as billing_mode_id,
        MonthlyAmount as monthly_amount,
        MonthlyPaymentsNumber as monthly_payments_number,
        IsDownPayment as is_down_payment,
        ProjectID as project_id,
        ActorID as actor_id,
        end_date_bq
    from source
)

select * from renamed
