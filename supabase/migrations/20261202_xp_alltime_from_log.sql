-- «Всё время» = только очки из xp_log (новые правила, с 30.11.2026).
-- Старые значения сохранены в private.xp_backup_20261202 (id, full_name, xp).
-- Откат: update public.profiles p set xp=b.xp from private.xp_backup_20261202 b where b.id=p.id;
create table if not exists private.xp_backup_20261202 as select id, full_name, xp, now() as saved_at from public.profiles;
update public.profiles p set xp = coalesce((select sum(l.amount) from public.xp_log l where l.student_id=p.id),0);
