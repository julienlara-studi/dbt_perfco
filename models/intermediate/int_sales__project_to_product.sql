with project_product as (
    select * from {{ ref('stg_ssms_sales__project_product') }}
    where end_date_bq = ''
),

product_collection as (
    select * from {{ ref('stg_ssms_sales__product_collection') }}
    where end_date_bq = ''
),

products as (
    select * from {{ ref('stg_ssms_sales__product') }}
    where end_date_bq = ''
),

projects as (
    select * from {{ ref('stg_ssms_sales__project') }}
    where end_date_bq = ''
),

joined as (
    select
        pp.project_id,
        pp.contract_id,
        prod.product_id,
        coalesce(proj.insert_ecole, pp.insert_ecole) as insert_ecole
    from project_product pp
    left join product_collection pc 
        on pc.product_collection_id = pp.product_collection_id 
        and pc.insert_ecole = pp.insert_ecole
    left join products prod 
        on prod.product_id = pc.parent_product_id 
        and prod.insert_ecole = pc.insert_ecole
    left join projects proj 
        on proj.project_id = pp.project_id 
        and proj.insert_ecole = pp.insert_ecole
    where prod.product_id is not null
      and (prod.name is null or prod.name <> 'Studi +')
      and (pp.is_free is null or pp.is_free = '0')
)

select * from joined
qualify row_number() over(partition by contract_id, insert_ecole order by product_id asc) = 1
