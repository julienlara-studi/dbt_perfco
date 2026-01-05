with source as (
    select * from {{ source('data_edg', 'silver_table_cf') }}
),

renamed as (
    select
        Date as date_prod,
        Annee_mois as annee_mois,
        Agent as agent_name,
        Agent_id as agent_id,
        TabCF_ID as tab_cf_id,
        flag_a_retirer,
        ManCo as manco,
        Business_Unit as business_unit,
        rdv,
        CF_dimensionnement as cf_dimensionnement,
        Matricule_CF as matricule_cf,
        Nouveau_Matricule_CF as nouveau_matricule_cf,
        MAIL_SF as mail_sf,
        MAIL_CICO_FAF as mail_cico_faf,
        MAIL_Assemblage_2 as mail_assemblage_2,
        MAIL_Assemblage_3 as mail_assemblage_3,
        Objectif as objectif,
        JO_max_per_month as jo_max_per_month,
        Objectif_equipe as objectif_equipe,
        nb_riq,
        pct_riq_actives,
        pct_riq_abandon,
        pct_traite,
        nb_riq_traite_avec_appel,
        nb_riq_traite_sans_appel,
        RIQ_Reached as riq_reached,
        Nb_tentatives as nb_tentatives,
        pct_riq_reached,
        pct_conversion_post_riq,
        nb_liens_paiement_envoyes,
        montant_envoye,
        montant_finance,
        nb_dossiers_acceptes,
        pct_accepte
    from source
)

select * from renamed
