# Smran (multi-user task tracker)

Sign up / sign in. Each user sees only their own tasks. Live countdown to every deadline. Tasks are sorted into an Eisenhower matrix (Do now, Delegate, Schedule, Eliminate). Overdue tasks stay marked until you mark them done. Repeating tasks, groups and edit supported.

Stack: static page + Supabase (Auth + Postgres + row level security) + Netlify static hosting. No server code, no phone alerts.

## Files

- `public/index.html` – UI: sign in/up, add and edit tasks, matrix board, groups, repeat, audio toggle
- `public/config.js` – your Supabase URL + anon/publishable key (public values)
- `supabase.sql` – fresh setup: table + RLS policy + grants
- `migrate-cutoffs.sql` – already have the table? Run this once to add urgency, importance and the cutoffs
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

## Eisenhower matrix

Each task has **Urgency** and **Importance**, both set to **Auto** by default, plus a cutoff for each.

- **Urgency**: Auto, Urgent, Not urgent. **Urgency cutoff**: None, 3, 7, 15, 30 or 45 days. Default None.
- **Importance**: Auto, Important, Not important. **Importance cutoff**: None, 7, 15, 30, 45 or 60 days. Default None.
- On **Auto**, the task turns urgent (or important) when its whole days left are equal to or less than the cutoff. 3d 5h left counts as 3 days. Overdue tasks always pass. **None** means it never changes by itself, so the task stays not urgent (or not important). Because both cutoffs default to None, a new task on Auto lands in Eliminate until you pick a cutoff or set Urgent or Important by hand.
- Pick Urgent / Not urgent / Important / Not important to fix a task by hand. The matching cutoff is then ignored and greyed out.
- Do now = urgent and important. Delegate = urgent, not important. Schedule = important, not urgent. Eliminate = neither.

**Days between repeats** is always shown beside Repeat. It is enabled only for "Every N days".

## Audio

The **Audio** pill beeps when a task turns overdue, then every 10 minutes while tasks stay overdue. It only works while the page is open, and the browser needs one click on the page first. It is off until you turn it on.

## Optional Google / GitHub sign-in

Enable the provider in Supabase (Authentication, Sign In / Providers), then add it to `public/config.js`:

```js
OAUTH_PROVIDERS: ["google", "github"],
```

Buttons show only for providers listed there.

## Groups

Every task has a group (default `General`). Type a new name in the Group field to create one. Filter chips appear once you have 2+ groups. **Move to group** on any task. **Rename** on a group header renames it for all its tasks.

Set up the database before groups existed? Run `migrate-groups.sql` once.

## Repeating tasks

Repeat: daily, weekly, monthly, yearly, every N days. **Done, schedule next** moves the deadline to the next future occurrence. Missed cycles are skipped. Monthly on the 31st clamps to month end. To stop a repeat for good, delete the task.

## Notes

- Do not disable RLS. It keeps every user's rows private.
- Free Supabase projects can pause after about a week of inactivity. Unpause in the Supabase dashboard if the site stops working.
