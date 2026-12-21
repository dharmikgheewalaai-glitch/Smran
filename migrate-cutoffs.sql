-- Run once in Supabase: SQL Editor -> New query -> blank snippet -> paste -> Run
-- Adds urgency, importance and both cutoffs. Safe to run twice.
-- Works whether or not you ran the older migrate-matrix.sql.

alter table public.tasks
  add column if not exists urgency text not null default 'auto'
    check (urgency in ('auto', 'urgent', 'normal'));

-- Importance: Auto / Important / Not important (replaces the old true/false column "important").
do $$
begin
  if not exists (select 1 from information_schema.columns
                 where table_schema = 'public' and table_name = 'tasks' and column_name = 'importance') then
    alter table public.tasks
      add column importance text not null default 'auto'
        check (importance in ('auto', 'important', 'normal'));
    -- keep what you chose before
    if exists (select 1 from information_schema.columns
               where table_schema = 'public' and table_name = 'tasks' and column_name = 'important') then
      update public.tasks set importance = case when important then 'important' else 'normal' end;
    end if;
  end if;
end $$;

-- Cutoffs in days. NULL means "None". No default: existing and new tasks start on None.
alter table public.tasks
  add column if not exists urgency_cutoff int
    check (urgency_cutoff is null or urgency_cutoff in (3, 7, 15, 30, 45));

alter table public.tasks
  add column if not exists importance_cutoff int
    check (importance_cutoff is null or importance_cutoff in (7, 15, 30, 45, 60));

-- If an earlier run gave these columns a default of 3 and 30, remove it. Harmless otherwise.
alter table public.tasks alter column urgency_cutoff drop default;
alter table public.tasks alter column importance_cutoff drop default;

-- Needed on newer Supabase projects, harmless on older ones.
-- Row level security still limits every user to their own rows.
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.tasks to authenticated;

notify pgrst, 'reload schema';
