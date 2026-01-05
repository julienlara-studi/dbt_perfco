with source as (
    select * from {{ source('data_edg', 'gs_dim_utm_medium_source') }}
),

renamed as (
    select
        UTM_Medium_SF as utm_medium_sf,
        UTM_Source as utm_source,
        Levier as levier
    from source
)

select * from renamed
