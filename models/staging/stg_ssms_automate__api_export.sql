with source as (
    select * from {{ source('ssms_automate', 'API_Automate_Export') }}
),

renamed as (
    select
        * -- Selecting * as this table has many columns used in the reporting view
    from source
)

select * from renamed
