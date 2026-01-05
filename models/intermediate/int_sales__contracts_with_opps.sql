with contracts as (
    select * from {{ ref('stg_ssms_sales__contract') }}
    where end_date_bq = ''
),

projects as (
    select * from {{ ref('stg_ssms_sales__project') }}
    where end_date_bq = ''
),

opportunities as (
    select * from {{ ref('stg_data_edg__opportunity_perfco') }}
    where flag_booking = 1 
      and STUDI_PRM_Project_ID__c is not null
      and CORE_OPP_TDivision__c is not null
),

contract_categories as (
    select * from {{ ref('stg_ssms_sales__contract_category') }}
    where end_date_bq = ''
),

joined as (
    select
        c.contract_id,
        c.project_id,
        c.insert_ecole,
        c.contract_category_id,
        c.total_amount,
        c.discount_ratio,
        c.payment_method,
        -- c.cash_excluding_taxes,
        safe_cast(null as float64) as cash_excluding_taxes,
        p.cash_excluding_taxes as project_cash_excluding_taxes,
        opp.opportunity_id as salesforce_opportunity_id,
        opp.STUDI_Contract_Duration__c as contract_duration,
        opp.flag_booking,
        cc.name as contract_category_name,
        cc.code as contract_category_code,
        sum(cast(c.total_amount as float64)) over (partition by opp.opportunity_id) as total_booking_amount_per_opp
    from contracts c
    left join projects p on c.project_id = p.project_id
    -- Join with opportunities on Project ID and Division (insert_ecole)
    inner join opportunities opp 
        on cast(c.project_id as string) = opp.STUDI_PRM_Project_ID__c 
        and lower(c.insert_ecole) = lower(opp.CORE_OPP_TDivision__c)
    left join contract_categories cc
        on c.contract_category_id = cc.contract_category_id 
        and c.insert_ecole = cc.insert_ecole
)

select * from joined
qualify row_number() over (partition by contract_id, insert_ecole order by contract_id) = 1
