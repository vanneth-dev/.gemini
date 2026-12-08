#!/usr/bin/env node
import os from "node:os";

const BRAIN_URL =
  process.env.BRAIN_URL ||
  "https://montcrhzhosanoxzcnjp.supabase.co/functions/v1/brain";
const BRAIN_API_KEY = process.env.BRAIN_API_KEY || "";

const [, , cmd, ...rest] = process.argv;

if (!cmd || !["save", "search", "list", "delete", "health"].includes(cmd)) {
  console.error(`Usage:
  brain health
  brain save "<content>" [--title "..."] [--category note|decision|preference|project|snippet|fact] [--tags a,b]
  brain search "<query>" [--limit 8] [--category ...]
  brain list [--limit 20] [--category ...]
  brain delete <id>`);
  process.exit(1);
}

if (!BRAIN_API_KEY) {
  console.error("Error: BRAIN_API_KEY env var is required.");
  process.exit(1);
}

function getFlag(args, name) {
  const idx = args.indexOf(`--${name}`);
  if (idx === -1 || idx + 1 >= args.length) return undefined;
  return args[idx + 1];
}

function getPositional(args) {
  const out = [];
  for (let i = 0; i < args.length; i++) {
    if (args[i].startsWith("--")) {
      i++;
      continue;
    }
    out.push(args[i]);
  }
  return out.join(" ").trim();
}

let payload = { action: cmd };

if (cmd === "save") {
  const content = getPositional(rest);
  if (!content) {
    console.error("Error: content is required.");
    process.exit(1);
  }
  const tagsRaw = getFlag(rest, "tags");
  payload = {
    action: "save",
    content,
    title: getFlag(rest, "title"),
    category: getFlag(rest, "category") || "note",
    tags: tagsRaw ? tagsRaw.split(",").map((s) => s.trim()).filter(Boolean) : [],
    source_device: process.env.BRAIN_DEVICE || os.hostname(),
  };
} else if (cmd === "search") {
  const query = getPositional(rest);
  if (!query) {
    console.error("Error: query is required.");
    process.exit(1);
  }
  payload = {
    action: "search",
    query,
    limit: Number(getFlag(rest, "limit") || 8),
    category: getFlag(rest, "category"),
  };
} else if (cmd === "list") {
  payload = {
    action: "list",
    limit: Number(getFlag(rest, "limit") || 20),
    category: getFlag(rest, "category"),
  };
} else if (cmd === "delete") {
  const id = Number(rest[0]);
  if (!id) {
    console.error("Error: numeric id is required.");
    process.exit(1);
  }
  payload = { action: "delete", id };
}

const res = await fetch(BRAIN_URL, {
  method: "POST",
  headers: {
    "Content-Type": "application/json",
    "x-brain-key": BRAIN_API_KEY,
  },
  body: JSON.stringify(payload),
});

const data = await res.json();
console.log(JSON.stringify(data, null, 2));
if (!res.ok) process.exit(1);
