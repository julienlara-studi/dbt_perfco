with source as (
    select * from {{ source('data_edg', 'silver_jira_issues') }}
),

renamed as (
    select
        Id as issue_id,
        start_date,
        end_date,
        CreatedDate as created_at,
        assignee_email,
        resolutiondate,
        -- ProjectKey as project_key,
        -- status_name
    from source
)

select * from renamed
