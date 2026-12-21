-- Run once in Supabase: SQL Editor -> New query -> blank snippet -> paste -> Run
-- Adds urgency and importance for the Eisenhower matrix. Safe to run twice.
-- Existing tasks become urgency "auto" (urgent when due within a day) and important.

alter table public.tasks
  add column if not exists urgency text not null default 'auto'
    check (urgency in ('auto', 'urgent', 'normal'));

alter table public.tasks
  add column if not exists important boolean not null default true;

-- Needed on newer Supabase projects, harmless on older ones.
-- Row level security still limits every user to their own rows.
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.tasks to authenticated;

notify pgrst, 'reload schema';
