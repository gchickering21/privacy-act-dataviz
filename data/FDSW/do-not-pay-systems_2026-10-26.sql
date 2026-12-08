-- One row per system with a Do Not Pay routine use in any live version:
-- the earliest notice that printed one, and whether the system's current record still does.
with dnp as (
  select v.system_of_records_id as sid, v.id as vid, v.is_current, n.document_number, n.publication_date,
         n.bundle_kind, n.title
  from sorn.sorn_routineuse ru
  join sorn.sorn_systemversion v on v.id = ru.system_version_id and v.deleted_at is null
  join federalregister.federalregister_sornnotice n on n.document_number = v.notice_id
  where ru.recipient_category = 'do_not_pay'
),
first_dnp as (
  select distinct on (sid) sid, document_number, publication_date, bundle_kind, title
  from dnp order by sid, publication_date, document_number
)
select coalesce(root.name, a.name) as department, a.name as agency, a.slug as agency_slug,
       s.system_number, s.current_name as system_name, s.status as system_status,
       f.publication_date as first_added_on, f.document_number as first_added_by,
       f.bundle_kind as first_notice_kind, f.title as first_notice_title,
       exists (select 1 from dnp d where d.sid = s.id and d.is_current) as current_version_prints_it
from first_dnp f
join sorn.sorn_systemofrecords s on s.id = f.sid
join agencies.federalregister_agency a on a.id = s.agency_id
left join agencies.federalregister_agency root on root.id = a.root_id
order by first_added_on, department, system_number
