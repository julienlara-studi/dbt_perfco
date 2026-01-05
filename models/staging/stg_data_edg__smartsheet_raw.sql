with source as (
    select * from {{ source('data_edg', 'ss_smartsheet_raw') }}
),

renamed as (
    select
        prm_id_produit as product_id,
        bu_rattachement,
        titre_formation_commercial_parcours as parcours,
        type_certification_cfmenu_deroulant as type_certification,
        certificateur_si_reconnu_rncp_rs as certificateur,
        filiere_marketing as filiere,
        niv_sortie_officiel as niveau_sortie,
        type_inscription,
        statut_pour_la_commercialisation as statut_commercialisation,
        filiere_exploitee_par_la_lex as filiere_lex,
        modifie_le
    from source
)

select * from renamed
