with source as (
    select * from {{ source('data_edg', 'silver_sf_paymentlink') }}
),

renamed as (
    select
        Id as payment_link_id,
        STUDI_Opportunity__c as opportunity_id,
        CreatedDate as created_at,
        STUDI_Amount_ToFund__c as amount_to_fund,
        STUDI_Status_Code__c as status_code,
        STUDI_Funded_Amount_Report__c as funded_amount,
        end_date
    from source
)

select * from renamed
