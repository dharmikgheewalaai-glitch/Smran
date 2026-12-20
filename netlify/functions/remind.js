import { createClient } from "@supabase/supabase-js";
import { buildMessage } from "../lib/messages.js";

const BRAND = "StillNotDone"; // shown at the start of every push title

// Runs every hour (UTC cron). Pings every user's pending tasks to their own ntfy topic.
export const config = { schedule: "0 * * * *" };

// hours between pings per state
const GAP = { upcoming: 24, "due-soon": 4, overdue: 3 };
const QUIET_START = 23; // IST hour, no pings from here...
const QUIET_END = 7; // ...until here

function istHour(d = new Date()) {
  return (d.getUTCHours() + 5 + (d.getUTCMinutes() >= 30 ? 1 : 0)) % 24;
}

function stateOf(t, now) {
  const ms = new Date(t.deadline) - now;
  if (ms < 0) return "overdue";
  if (ms < 24 * 3600e3) return "due-soon";
  return "upcoming";
}

export default async () => {
  const { SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY } = process.env;
  if (!SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY) {
    console.log("SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY not set, skip");
    return;
  }

  const h = istHour();
  if (h >= QUIET_START || h < QUIET_END) {
    console.log("quiet hours, skip");
    return;
  }

  // service role key bypasses row level security: server only, never in browser
  const sb = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, {
    auth: { persistSession: false },
  });

  const { data: tasks, error: e1 } = await sb.from("tasks").select("*").eq("status", "pending");
  if (e1) return console.log("tasks query failed", e1.message);

  const { data: profiles, error: e2 } = await sb.from("profiles").select("user_id, ntfy_topic");
  if (e2) return console.log("profiles query failed", e2.message);

  const topicOf = Object.fromEntries(profiles.map((p) => [p.user_id, p.ntfy_topic]));
  const now = new Date();

  for (const t of tasks) {
    const topic = topicOf[t.user_id];
    if (!topic) continue;
    if (t.snooze_until && new Date(t.snooze_until) > now) continue;

    const s = stateOf(t, now);
    const hrs = (now - new Date(t.last_reminded || 0)) / 3600e3;
    if (hrs < GAP[s]) continue;

    const msg = buildMessage({
      state: s,
      ms: new Date(t.deadline) - now,
      task: t.title,
      group: t.group_name,
      brand: BRAND,
      lang: process.env.REMINDER_LANG || "both",
    });

    // JSON publish: safe for Devanagari (plain HTTP headers can't carry it)
    const res = await fetch("https://ntfy.sh", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ topic, ...msg }),
    });

    if (res.ok) {
      const { error } = await sb
        .from("tasks")
        .update({ last_reminded: now.toISOString() })
        .eq("id", t.id);
      if (error) console.log("update failed", t.id, error.message);
    } else {
      console.log("ntfy failed", res.status);
    }
  }
};
