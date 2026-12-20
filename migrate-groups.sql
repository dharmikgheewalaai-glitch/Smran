-- Already ran supabase.sql before groups existed? Run this once instead.
-- Supabase: SQL Editor -> New query -> paste -> Run

alter table public.tasks
  add column if not exists group_name text not null default 'General';
