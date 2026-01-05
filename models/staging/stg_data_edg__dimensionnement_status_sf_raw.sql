with source as (
    select * from {{ source('data_edg', 'gs_dimensionnement_status_sf_raw') }}
),

renamed as (
    select
        `Sous-status` as sous_status,
        BUCKETS as buckets,
        sales_status,
        Financement as financement,
        `Sous-status_2` as sous_status_2
    from source
)

select * from renamed
