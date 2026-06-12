import fs from "node:fs";

loadDotEnv();

const baseURL = process.env.OBLI_API_BASE_URL || `http://127.0.0.1:${process.env.PORT || 8787}`;
const audioPath = process.env.OBLI_TRANSCRIPTION_AUDIO_PATH || process.argv[2];

function loadDotEnv(path = ".env") {
  if (!fs.existsSync(path)) {
    return;
  }

  const text = fs.readFileSync(path, "utf8");
  for (const line of text.split(/\r?\n/)) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith("#")) continue;
    const index = trimmed.indexOf("=");
    if (index === -1) continue;
    const key = trimmed.slice(0, index).trim();
    let value = trimmed.slice(index + 1).trim();
    if ((value.startsWith('"') && value.endsWith('"')) || (value.startsWith("'") && value.endsWith("'"))) {
      value = value.slice(1, -1);
    }
    process.env[key] ??= value;
  }
}

async function request(path, options = {}) {
  const response = await fetch(`${baseURL}${path}`, {
    headers: {
      Accept: "application/json",
      ...options.headers,
    },
    ...options,
  });
  const text = await response.text();
  const json = text ? JSON.parse(text) : {};
  if (!response.ok) {
    throw new Error(`${options.method || "GET"} ${path} failed: ${response.status} ${text}`);
  }
  return json;
}

const health = await request("/health");
console.log("health", {
  ok: health.ok,
  runtime: health.runtime,
  openAIConfigured: health.openAIConfigured,
  procoreConfigured: health.procoreConfigured,
  supabaseConfigured: health.supabaseConfigured,
});

if (audioPath) {
  const audio = fs.readFileSync(audioPath);
  const formData = new FormData();
  formData.set("audio", new Blob([audio]), audioPath.split("/").at(-1) || "voice-note.m4a");
  const result = await request("/api/transcriptions", {
    method: "POST",
    body: formData,
  });
  console.log("transcription", {
    hasTranscript: Boolean(result.transcript),
    transcriptPreview: String(result.transcript || "").slice(0, 80),
    durationSeconds: result.durationSeconds,
  });
}

console.log("fastapi smoke check complete");
