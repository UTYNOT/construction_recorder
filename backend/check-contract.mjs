import fs from "node:fs";

loadDotEnv();

const baseURL = process.env.OBLI_API_BASE_URL || `http://127.0.0.1:${process.env.PORT || 8787}`;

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
      ...(options.body && !(options.body instanceof FormData) ? { "Content-Type": "application/json" } : {}),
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
console.log("health", health);

const start = await request("/api/procore/oauth/start", {
  method: "POST",
  body: JSON.stringify({}),
});
console.log("oauth start", start);

const complete = await request("/api/procore/oauth/complete", {
  method: "POST",
  body: JSON.stringify({ callbackURL: start.authorizationURL }),
});
console.log("oauth complete", {
  user: complete.user,
  isProcoreConnected: complete.isProcoreConnected,
  hasSessionToken: Boolean(complete.sessionToken),
});

const auth = { Authorization: `Bearer ${complete.sessionToken}` };
console.log("session", await request("/api/auth/session", { headers: auth }));
console.log("projects", await request("/api/procore/projects", { headers: auth }));
console.log("directory", await request("/api/procore/directory?company_id=C-117&project_id=P-2184", { headers: auth }));

const rfi = await request("/api/procore/rfis", {
  method: "POST",
  headers: { ...auth, "Idempotency-Key": "contract-rfi-key" },
  body: JSON.stringify({
    localID: "11111111-1111-1111-1111-111111111111",
    idempotencyKey: "contract-rfi-key",
    subject: "Rebar conflict",
    question: "Confirm direction.",
    kind: "Question",
    dueDate: "2026-01-01T00:00:00Z",
    rfiManager: "Nora Kim",
    rfiManagerProcoreID: "D-1",
    assignees: "Elena Voss",
    assigneeProcoreIDs: ["D-2"],
    projectID: "P-2184",
    companyID: "C-117",
    attachmentLocalIDs: [],
  }),
});
console.log("rfi", rfi);

console.log(
  "status",
  await request(`/api/procore/rfis/${rfi.rfi.id}/status?company_id=C-117&project_id=P-2184`, { headers: auth }),
);

console.log(
  "note",
  await request(`/api/procore/rfis/${rfi.rfi.id}?company_id=C-117&project_id=P-2184`, {
    method: "PATCH",
    headers: { ...auth, "Idempotency-Key": "contract-note-key" },
    body: JSON.stringify({
      note: "AI context missed the revised embed detail.",
      loggedNote: "AI context missed the revised embed detail.",
      updateType: "field_note",
    }),
  }),
);

console.log("contract check complete");
