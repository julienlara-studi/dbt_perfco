with source as (
    select * from {{ source('suivi_assiduite_cc', 'fusion_compta_automatique_ARCH_PBI') }}
),

renamed as (
    select
        * -- Selecting * for now as this source has many columns mapped directly in the view
    from source
)

select * from renamed
