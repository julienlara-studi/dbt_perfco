with source as (
    select * from {{ source('data_edg', 'GS_dimensionnement_cf') }}
),

renamed as (
    select
        ManCo as manco,
        Business_Unit as business_unit,
        rdv,
        CF_sur_SalesForce as cf_salesforce,
        Ann__e_Mois as annee_mois,
        Matricule_CF as matricule_cf,
        Nouveau_Matricule_CF as nouveau_matricule_cf,
        MAIL_SF as mail_sf,
        MAIL_CICO_FAF as mail_cico_faf,
        MAIL_Assemblage_2 as mail_assemblage_2,
        MAIL_Assemblage_3 as mail_assemblage_3,
        Objectif as objectif,
        Objectif_equipe as objectif_equipe,
        -- Date_prod as date_prod_dim,
    from source
)

select * from renamed
