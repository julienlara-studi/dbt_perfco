with source as (
    select * from {{ source('data_edg', 'gs_dimensionnement_equipe_support_raw') }}
),

renamed as (
    select
        Mail_SF as mail_sf,
        Fonction as fonction,
        Collaborateur_trice as collaborateur_trice,
        Manager as manager,
        `Année___Mois` as annee_mois
    from source
)

select * from renamed
