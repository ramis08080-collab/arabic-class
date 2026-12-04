-- Видеокласс: «кто я». Вызывается видеосервером (live.darulmaarif.ru) с токеном самого пользователя.
-- Только читает: роль, имя, для ученика — его классы (учитель + мужской/женский), для учителя — какие классы у него есть.
-- Существующие таблицы и функции не затронуты. Применено в базе 2026-12-04.
create or replace function public.live_whoami()
returns json
language sql
stable
security definer
set search_path to 'public'
as $$
  select json_build_object(
    'id', p.id,
    'name', coalesce(nullif(btrim(p.full_name), ''), 'Без имени'),
    'role', p.role,
    'sections', case when p.role = 'teacher' then
        (select coalesce(json_agg(distinct g.section), '[]'::json)
           from groups g where g.teacher_id = p.id and g.archived_at is null and g.section is not null)
      end,
    'classes', case when p.role <> 'teacher' then
        (select coalesce(json_agg(json_build_object('teacher_id', g.teacher_id, 'section', g.section)), '[]'::json)
           from group_members m join groups g on g.id = m.group_id
          where m.student_id = p.id and g.archived_at is null and g.section is not null)
      end)
  from profiles p
  where p.id = auth.uid()
$$;

revoke all on function public.live_whoami() from public;
revoke all on function public.live_whoami() from anon;
grant execute on function public.live_whoami() to authenticated;
