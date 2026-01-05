with source as (
    select * from {{ source('data_edg', 'silver_sf_account') }}
),

renamed as (
    select
        Id as account_id,
        CORE_Gender__pc,
        CORE_Main_Nationality__pc,
        CORE_Professional_situation__pc,
        CORE_Professional_Title__pc,
        Industry,
        PersonBirthDate,
        PersonMailingCity,
        PersonMailingPostalCode,
        STUDI_Diplome_requis_obtention__c,
        STUDI_enquete_metier__c,
        STUDI_SituationMaritale__pc,
        end_date
    from source
)

select * from renamed
