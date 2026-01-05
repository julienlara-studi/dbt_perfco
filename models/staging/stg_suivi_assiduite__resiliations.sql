with source as (
    select * from {{ source('suivi_assiduite_cockpit', 'GS_Resiliations_Retractations_STUDI') }}
),

renamed as (
    select
        ID_PRM as id_prm,
        Lien_Opportunite_SF as lien_opportunite_sf,
        Date_de_resiliation as date_de_resiliation,
        Delai as delai,
        Decommission as decommission
    from source
)

select * from renamed
