# StillNotDone (multi-user task reminder)

Sign up / sign in. Each user has own tasks. Tasks nag until marked done. Overdue keeps pinging. Repeating tasks supported.

Stack: static page + Supabase (Auth + Postgres + row level security) + Netlify scheduled function + ntfy.sh push.

## Files

- `public/index.html` – UI: sign in/up, tasks, repeat, snooze
- `public/config.js` – your Supabase URL + anon key (public values)
- `supabase.sql` – tables, RLS policies, signup trigger
- `migrate-groups.sql` – only if you set up the database before groups existed
- `netlify/functions/remind.js` – hourly cron, pings every user's tasks
- `netlify/lib/messages.js` – push text (Sanskrit / English)
- `netlify.toml`, `package.json`

## Setup

### 1. Supabase (free)
1. supabase.com → New project.
2. SQL Editor → New query → paste `supabase.sql` → Run.
3. Project Settings → API. Copy **Project URL**, **anon public** key, **service_role** key.
4. Authentication → Providers → Email is on by default.
   - Testing fast: Authentication → Sign In / Providers → Email → turn off "Confirm email".
   - Real use: keep it on, users confirm by email.
5. Authentication → URL Configuration → set **Site URL** to your Netlify URL (after step 3 below), so confirmation links land on your site.

### 2. Config
Edit `public/config.js`: paste Project URL + anon key. Commit. (Anon key is meant to be public. RLS protects data.)

### 3. Netlify
1. Push folder to GitHub.
2. Netlify → Add new site → Import from Git → pick repo → Deploy.
3. Add env vars (project-level, or team-level scoped to this project). Scopes: **Functions** + **Runtime**. Context: include **Production**.
   - `SUPABASE_URL` = Project URL
   - `SUPABASE_SERVICE_ROLE_KEY` = service_role key (SECRET. Never put in config.js or browser code.)
4. Redeploy after setting env vars.

### 4. Use
1. Open site → Sign up → confirm email (if on) → Sign in.
2. Page shows your private ntfy topic. Install **ntfy** app → Subscribe to that topic.
3. Add tasks.

## Ping schedule

| State | Gap |
|---|---|
| upcoming (>24h left) | every 24h |
| due-soon (<24h left) | every 4h |
| overdue | every 3h until Done |

Quiet hours 23:00–07:00 IST (same for all users). Change `GAP`, `QUIET_START`, `QUIET_END` in `remind.js`.

## Push language (Sanskrit)

Phone alerts speak Sanskrit by default, with an English line under them. Set env var `REMINDER_LANG` in Netlify (Functions + Runtime scope):

- `both` (default): Sanskrit + English line
- `sa`: Sanskrit only
- `en`: English only

| State | Sanskrit | Meaning |
|---|---|---|
| upcoming | कार्यं स्मर | Remember the task |
| due soon | अवधिः समीपे | Deadline is near |
| overdue | अवधिः अतिक्रान्तः, उत्तिष्ठ, कार्यं समापय | Deadline passed. Arise, finish the task |

Numbers use Devanagari digits. Text lives in `netlify/lib/messages.js`. Have a Sanskrit scholar review the wording before public use. Push is sent as JSON to ntfy so Devanagari works.

## Groups

Every task has a group (default `General`). Type a new name in the Group field to create one. Existing names autocomplete.

- Tasks show in sections, one per group. Group with the most urgent open task goes first.
- Filter chips appear once you have 2+ groups. A marigold dot on a chip means that group has overdue tasks.
- The big countdown at the top follows the selected chip.
- **Move to group** on any task. **Rename** on a group header renames it for all its tasks.
- A group disappears when its last task is deleted or moved.
- Phone pings get a `Group: ` prefix unless the group is `General`.

Already ran `supabase.sql` before groups existed? Run `migrate-groups.sql` once in the SQL Editor.

## Repeating tasks

Repeat: daily, weekly, monthly, yearly, every N days.
- **Done (next cycle)** → deadline jumps to next future occurrence, status pending, ping timer reset.
- Missed cycles skipped.
- Monthly on 31st clamps to month end.
- Stop repeating for good: Delete.

## Notes

- Security: RLS makes every user see only own rows. Do not disable RLS.
- Scheduled functions run only on production deploys.
- ntfy topic is the only secret for push. Random per user, generated on signup.
- Free Supabase projects can pause after about a week of inactivity. If the site stops working, unpause it in the Supabase dashboard.
