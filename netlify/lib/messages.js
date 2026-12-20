// Builds push text for ntfy in Sanskrit, English, or both.
// Mode comes from env REMINDER_LANG: "sa" | "en" | "both" (default "both").

const DEV_DIGITS = "०१२३४५६७८९";
export const dev = (n) => String(n).replace(/\d/g, (d) => DEV_DIGITS[Number(d)]);

function parts(ms) {
  const abs = Math.abs(ms);
  return {
    d: Math.floor(abs / 86400e3),
    h: Math.floor((abs % 86400e3) / 3600e3),
    m: Math.floor((abs % 3600e3) / 60e3),
  };
}

export function leftEn(ms) {
  const { d, h, m } = parts(ms);
  if (d > 0) return `${d}d ${h}h`;
  if (h > 0) return `${h}h ${m}m`;
  return `${m}m`;
}

// दिवसाः = days, होराः = hours, अल्पः कालः = little time
export function leftSa(ms) {
  const { d, h } = parts(ms);
  if (d > 0) return `${dev(d)} दिवसाः ${dev(h)} होराः`;
  if (h > 0) return `${dev(h)} होराः`;
  return "अल्पः कालः";
}

const SA = {
  // "Remember the task. Do it before the deadline."
  upcoming: { title: "कार्यं स्मर", action: "अवधेः पूर्वं कार्यं कुरु", time: "शेषः कालः" },
  // "The deadline is near. Do the task quickly."
  "due-soon": { title: "अवधिः समीपे", action: "शीघ्रं कार्यं कुरु", time: "शेषः कालः" },
  // "The deadline has passed. Arise, complete the task."
  overdue: { title: "अवधिः अतिक्रान्तः", action: "उत्तिष्ठ, कार्यं समापय", time: "अतिक्रान्तः कालः" },
};

const EN = {
  upcoming: { action: "Remember the task. Finish before the deadline." },
  "due-soon": { action: "Deadline is near. Do the task now." },
  overdue: { action: "Deadline passed. Arise and finish the task." },
};

/**
 * @param {{state: "upcoming"|"due-soon"|"overdue", ms: number, task: string, group?: string, brand?: string, lang?: string}} o
 * ms = deadline minus now (negative when overdue)
 */
export function buildMessage({ state, ms, task, group, brand = "", lang = "both" }) {
  const mode = ["sa", "en", "both"].includes(lang) ? lang : "both";
  const label = group && group !== "General" ? `${group}: ` : "";
  const sa = SA[state];
  const en = EN[state];
  const enTitle = state === "overdue" ? `${leftEn(ms)} overdue` : `due in ${leftEn(ms)}`;
  const prefix = brand ? `${brand}: ` : "";

  const saLines = [`${label}${task}`, sa.action, `${sa.time}: ${leftSa(ms)}`];
  const enLines = [`${label}${task}`, en.action];

  let title;
  let lines;
  if (mode === "sa") {
    title = `${prefix}${sa.title}`;
    lines = saLines;
  } else if (mode === "en") {
    title = `${prefix}${enTitle}`;
    lines = enLines;
  } else {
    title = `${prefix}${sa.title} | ${enTitle}`;
    lines = [...saLines, `(${en.action})`];
  }

  return {
    title,
    message: lines.join("\n"),
    priority: state === "overdue" ? 4 : 3,
    tags: [state === "overdue" ? "rotating_light" : "alarm_clock"],
  };
}
