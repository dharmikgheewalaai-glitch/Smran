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

-- Cutoffs in days. NULL means "None". Existing tasks get 3 and 30.
alter table public.tasks
  add column if not exists urgency_cutoff int default 'none'
    check (urgency_cutoff is null or urgency_cutoff in (3, 7, 15, 30, 45));

alter table public.tasks
  add column if not exists importance_cutoff int default 30
    check (importance_cutoff is null or importance_cutoff in (7, 15, 30, 45, 60));

-- Needed on newer Supabase projects, harmless on older ones.
-- Row level security still limits every user to their own rows.
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.tasks to authenticated;

notify pgrst, 'reload schema';
