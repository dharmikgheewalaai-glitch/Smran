# Smran (multi-user task tracker)

Sign up / sign in. Each user sees only their own tasks. Live countdown to every deadline. Overdue tasks stay on top until you mark them done. Repeating tasks and groups supported.

Stack: static page + Supabase (Auth + Postgres + row level security) + Netlify static hosting. No server code, no phone alerts.

## Files

- `public/index.html` – UI: sign in/up, tasks, groups, repeat
- `public/config.js` – your Supabase URL + anon/publishable key (public values)
- `supabase.sql` – table + RLS policy
- `migrate-groups.sql` – only if your database was set up before groups existed
- `netlify.toml`

## Setup

### 1. Supabase (free)
1. supabase.com → New project.
2. SQL Editor → New query → blank snippet → paste `supabase.sql` → Run.
3. Project Settings → API. Copy **Project URL** (`https://<project-id>.supabase.co`) and the **anon / publishable** key. Never use the service_role / secret key.
4. Authentication → Sign In / Providers → Email is on by default. For fast testing turn off "Confirm email".
5. Authentication → URL Configuration → set **Site URL** to your Netlify URL.

### 2. Config
Edit `public/config.js`: paste Project URL + key. Commit. (The anon key is meant to be public. RLS protects data.)

### 3. Netlify
1. Push folder to GitHub.
2. Netlify → Add new site → Import from Git → pick repo.
3. Branch `main`, build command empty, publish directory `public`. Deploy.
No environment variables needed.

## Groups

Every task has a group (default `General`). Type a new name in the Group field to create one. Filter chips appear once you have 2+ groups. **Move to group** on any task. **Rename** on a group header renames it for all its tasks.

Set up the database before groups existed? Run `migrate-groups.sql` once.

## Repeating tasks

Repeat: daily, weekly, monthly, yearly, every N days. **Done, schedule next** moves the deadline to the next future occurrence. Missed cycles are skipped. Monthly on the 31st clamps to month end. To stop a repeat for good, delete the task.

## Notes

- Do not disable RLS. It keeps every user's rows private.
- Free Supabase projects can pause after about a week of inactivity. Unpause in the Supabase dashboard if the site stops working.
