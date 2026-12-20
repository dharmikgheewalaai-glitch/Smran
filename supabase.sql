-- Run once in Supabase: SQL Editor -> New query -> paste -> Run

create table public.profiles (
  user_id uuid primary key references auth.users on delete cascade,
  -- random private ntfy topic per user, used for phone push
  ntfy_topic text not null unique
    default ('tasks-' || replace(gen_random_uuid()::text, '-', ''))
);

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
  done_count int not null default 0,
  status text not null default 'pending' check (status in ('pending','done')),
  done_at timestamptz,
  last_reminded timestamptz,
  snooze_until timestamptz,
  created_at timestamptz not null default now()
);

create index tasks_user_idx on public.tasks (user_id);
create index tasks_pending_idx on public.tasks (status) where status = 'pending';

-- Row level security: each user sees and edits only own rows
alter table public.profiles enable row level security;
alter table public.tasks enable row level security;

create policy "own profile read" on public.profiles
  for select using (auth.uid() = user_id);

create policy "own tasks all" on public.tasks
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Auto-create profile (with ntfy topic) when someone signs up
create function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (user_id) values (new.id);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
