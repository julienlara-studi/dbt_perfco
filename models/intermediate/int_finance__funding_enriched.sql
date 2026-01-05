with funding as (
    select * from {{ ref('stg_ssms_sales__funding') }}
    where end_date_bq = ''
),

billing_types as (
    select * from {{ ref('stg_ssms_sales__billing_type') }}
    where end_date_bq = ''
),

billing_modes as (
    select * from {{ ref('stg_ssms_sales__billing_mode') }}
    where end_date_bq = ''
),

actors as (
    select * from {{ ref('stg_ssms_sales__actor') }}
    where end_date_bq = ''
),

public_funding as (
    select * from {{ ref('stg_ssms_sales__public_funding') }}
    where end_date_bq = ''
),

public_institutes as (
    select * from {{ ref('stg_ssms_sales__public_institute') }}
    where end_date_bq = ''
),

joined as (
    select
        f.contract_id,
        f.insert_ecole,
        f.billing_type_id,
        bt.name as billing_type_name,
        f.billing_mode_id,
        bm.name as billing_mode_name,
        f.monthly_amount,
        f.monthly_payments_number,
        f.is_down_payment,
        pi.name as public_institute_name,
        pi.public_institute_id
    from funding f
    left join billing_types bt 
        on f.billing_type_id = bt.billing_type_id 
        and f.insert_ecole = bt.insert_ecole
    left join billing_modes bm 
        on f.billing_mode_id = bm.billing_mode_id 
        and f.insert_ecole = bm.insert_ecole
    left join actors a 
        on f.project_id = a.project_id 
        and f.actor_id = a.actor_id 
        and f.insert_ecole = a.insert_ecole
    left join public_funding pf 
        on a.actor_id = pf.actor_id 
        and a.insert_ecole = pf.insert_ecole
    left join public_institutes pi 
        on pf.public_institute_id = pi.public_institute_id 
        and pf.insert_ecole = pi.insert_ecole
)

select * from joined
qualify row_number() over (partition by contract_id, insert_ecole order by public_institute_id asc) = 1
