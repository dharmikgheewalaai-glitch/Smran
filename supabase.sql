-- Fresh setup only. Run once in Supabase: SQL Editor -> New query -> blank snippet -> paste -> Run
-- Already have the tasks table? Run migrate-cutoffs.sql instead.

create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  title text not null,
  group_name text not null default 'General',
  deadline timestamptz not null,
  repeat text not null default 'none'
    check (repeat in ('none','daily','weekly','monthly','yearly','custom')),
  every_days int not null default 1 check (every_days >= 1),
  anchor_day int,
  urgency text not null default 'auto' check (urgency in ('auto','urgent','normal')),
  urgency_cutoff int check (urgency_cutoff is null or urgency_cutoff in (3,7,15,30,45)),
  importance text not null default 'auto' check (importance in ('auto','important','normal')),
  importance_cutoff int check (importance_cutoff is null or importance_cutoff in (7,15,30,45,60)),
  done_count int not null default 0,
  status text not null default 'pending' check (status in ('pending','done')),
  done_at timestamptz,
  created_at timestamptz not null default now()
);

create index tasks_user_idx on public.tasks (user_id);

-- Row level security: each user sees and edits only own rows
alter table public.tasks enable row level security;

create policy "own tasks all" on public.tasks
  for all to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Needed on newer Supabase projects, harmless on older ones
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.tasks to authenticated;

notify pgrst, 'reload schema';
