with smartsheet as (
    select * from {{ ref('stg_data_edg__smartsheet_raw') }}
    where product_id is not null
      and safe_cast(product_id as float64) is not null
),

renamed as (
    select
        cast(safe_cast(product_id as float64) as int64) as product_id,
        case
            when lower(trim(bu_rattachement)) = 'academee' then 'ACADEMEE'
            else 'STUDI'
        end as insert_ecole,
        parcours,
        type_certification,
        certificateur,
        filiere,
        niveau_sortie,
        type_inscription,
        statut_commercialisation,
        filiere_lex
    from smartsheet
)

select * from renamed
qualify row_number() over (partition by product_id, insert_ecole order by product_id) = 1
