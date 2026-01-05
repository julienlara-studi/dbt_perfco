with source as (
    select * from {{ source('data_edg', 'fact_appels_cf') }}
),

renamed as (
    select
        Agent as agent_name,
        Date as call_date,
        nb_appels
    from source
)

select * from renamed
