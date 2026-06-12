import http from "node:http";
import crypto from "node:crypto";
import fs from "node:fs";
import { URL } from "node:url";

loadDotEnv();

const env = process.env;
const port = Number(env.PORT || 8791);
const procoreEnabled = env.PROCORE_ENABLED === "true";
const openAIEnabled = Boolean(env.OPENAI_API_KEY);
const sessionSecret = env.OBLI_SESSION_SECRET || "local-dev-session-secret";
const defaultTranscriptionModel = env.TRANSCRIPTION_MODEL || "gpt-4o-transcribe";
const defaultExtractionModel = env.RFI_EXTRACTION_MODEL || "gpt-5.4-mini";
const procoreAPIBaseURL = env.PROCORE_API_BASE_URL || env.PROCORE_BASE_URL || "https://sandbox.procore.com";

const mockUser = {
  displayName: env.OBLI_MOCK_DISPLAY_NAME || "Sam Carter",
  email: env.OBLI_MOCK_EMAIL || "sam.carter@example.com",
  procoreUserID: env.PROCORE_USER_ID || "U-204",
  procoreCompanyID: env.PROCORE_COMPANY_ID || "C-117",
};

const mockProjects = [
  {
    id: env.PROCORE_PROJECT_ID || "P-2184",
    companyID: env.PROCORE_COMPANY_ID || "C-117",
    name: env.OBLI_MOCK_PROJECT_NAME || "Mercer Tower",
    code: env.OBLI_MOCK_PROJECT_CODE || "MER-L2",
  },
];

const mockDirectory = [
  {
    id: env.PROCORE_RFI_MANAGER_ID || "D-1",
    name: env.OBLI_MOCK_RFI_MANAGER || "Nora Kim",
    role: "RFI manager",
  },
  {
    id: env.OBLI_MOCK_ASSIGNEE_ID || "D-2",
    name: env.OBLI_MOCK_ASSIGNEE || "Elena Voss",
    role: "Structural engineer",
  },
  {
    id: env.OBLI_MOCK_FOREMAN_ID || "D-3",
    name: env.OBLI_MOCK_FOREMAN || "Marco Silva",
    role: "Foreman",
  },
];

const sessions = new Map();
const oauthStates = new Map();
const rfiRecords = new Map();
const attachmentRecords = new Map();
const noteRecords = new Map();

function loadDotEnv(path = ".env") {
  if (!fs.existsSync(path)) {
    return;
  }

  const text = fs.readFileSync(path, "utf8");
  for (const line of text.split(/\r?\n/)) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith("#")) {
      continue;
    }
    const index = trimmed.indexOf("=");
    if (index === -1) {
      continue;
    }
    const key = trimmed.slice(0, index).trim();
    let value = trimmed.slice(index + 1).trim();
    if ((value.startsWith('"') && value.endsWith('"')) || (value.startsWith("'") && value.endsWith("'"))) {
      value = value.slice(1, -1);
    }
    process.env[key] ??= value;
  }
}

function jsonResponse(res, statusCode, body) {
  const payload = JSON.stringify(body);
  res.writeHead(statusCode, {
    "Content-Type": "application/json",
    "Content-Length": Buffer.byteLength(payload),
  });
  res.end(payload);
}

function emptyResponse(res, statusCode = 204) {
  res.writeHead(statusCode);
  res.end();
}

function errorResponse(res, statusCode, code, message) {
  jsonResponse(res, statusCode, { error: { code, message } });
}

function requiredEnv(name) {
  const value = env[name];
  if (!value) {
    const error = new Error(`${name} is required when PROCORE_ENABLED=true.`);
    error.statusCode = 500;
    throw error;
  }
  return value;
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    req.on("data", (chunk) => chunks.push(chunk));
    req.on("end", () => resolve(Buffer.concat(chunks)));
    req.on("error", reject);
  });
}

async function readJSON(req) {
  const body = await readBody(req);
  if (body.length === 0) {
    return {};
  }

  try {
    return JSON.parse(body.toString("utf8"));
  } catch {
    const error = new Error("Request body must be valid JSON.");
    error.statusCode = 400;
    throw error;
  }
}

function createToken() {
  return crypto.randomBytes(32).toString("base64url");
}

function hashToken(token) {
  return crypto.createHmac("sha256", sessionSecret).update(token).digest("hex");
}

function createSession(user = mockUser) {
  const token = createToken();
  const expiresAt = new Date(Date.now() + 1000 * 60 * 60 * 8).toISOString();
  sessions.set(hashToken(token), {
    user,
    expiresAt,
    revokedAt: null,
    createdAt: new Date().toISOString(),
  });
  return { token, expiresAt, user };
}

function sessionResponse(session) {
  return {
    sessionToken: session.token,
    expiresAt: session.expiresAt,
    isProcoreConnected: true,
    user: session.user,
  };
}

function bearerToken(req) {
  const value = req.headers.authorization || "";
  const match = value.match(/^Bearer\s+(.+)$/i);
  return match?.[1] || null;
}

function requireSession(req, res) {
  const token = bearerToken(req);
  if (!token) {
    errorResponse(res, 401, "missing_session", "Authorization bearer token is required.");
    return null;
  }

  const session = sessions.get(hashToken(token));
  if (!session || session.revokedAt) {
    errorResponse(res, 401, "invalid_session", "Session is missing, expired, or revoked.");
    return null;
  }

  if (new Date(session.expiresAt).getTime() <= Date.now()) {
    errorResponse(res, 401, "expired_session", "Session has expired.");
    return null;
  }

  return { token, ...session };
}

function authorizationURLForState(state) {
  const redirectURI = env.PROCORE_REDIRECT_URI || "obli://auth/procore/callback";
  if (!procoreEnabled) {
    return `${redirectURI}?code=mock-code&state=${encodeURIComponent(state)}`;
  }

  const authURL = new URL(env.PROCORE_AUTHORIZATION_URL || "https://login.procore.com/oauth/authorize");
  authURL.searchParams.set("response_type", "code");
  authURL.searchParams.set("client_id", env.PROCORE_CLIENT_ID || "");
  authURL.searchParams.set("redirect_uri", redirectURI);
  authURL.searchParams.set("state", state);
  return authURL.toString();
}

function idempotencyKey(req, body) {
  return req.headers["idempotency-key"] || body.idempotencyKey || createToken();
}

function extractMultipartFilename(req, body) {
  const contentType = req.headers["content-type"] || "";
  const boundary = contentType.match(/boundary=([^;]+)/i)?.[1];
  if (!boundary) {
    return "attachment";
  }
  const text = body.toString("latin1");
  const disposition = text.match(/Content-Disposition: form-data;[^\n]*filename="([^"]+)"/i);
  return disposition?.[1] || "attachment";
}

function multipartFileFromRequest(req, body, fallbackName) {
  const contentType = req.headers["content-type"] || "";
  const boundary = contentType.match(/boundary=([^;]+)/i)?.[1];
  if (!boundary) {
    return {
      fileName: fallbackName,
      mimeType: "application/octet-stream",
      data: body,
    };
  }

  const boundaryBuffer = Buffer.from(`--${boundary}`);
  const headerSeparator = Buffer.from("\r\n\r\n");
  let cursor = body.indexOf(boundaryBuffer);
  while (cursor !== -1) {
    const headerStart = cursor + boundaryBuffer.length + 2;
    const headerEnd = body.indexOf(headerSeparator, headerStart);
    if (headerEnd === -1) {
      break;
    }

    const headers = body.slice(headerStart, headerEnd).toString("utf8");
    const nextBoundary = body.indexOf(boundaryBuffer, headerEnd + headerSeparator.length);
    if (nextBoundary === -1) {
      break;
    }

    if (/filename="/i.test(headers)) {
      const fileStart = headerEnd + headerSeparator.length;
      const fileEnd = Math.max(fileStart, nextBoundary - 2);
      return {
        fileName: headers.match(/filename="([^"]+)"/i)?.[1] || fallbackName,
        mimeType: headers.match(/Content-Type:\s*([^\r\n]+)/i)?.[1] || "application/octet-stream",
        data: body.slice(fileStart, fileEnd),
      };
    }

    cursor = nextBoundary;
  }

  return {
    fileName: fallbackName,
    mimeType: "application/octet-stream",
    data: body,
  };
}

async function openAIRequest(path, body) {
  const response = await fetch(`https://api.openai.com/v1${path}`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${env.OPENAI_API_KEY}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(body),
  });

  const text = await response.text();
  const json = text ? JSON.parse(text) : {};
  if (!response.ok) {
    const message = json.error?.message || text || `OpenAI request failed with HTTP ${response.status}.`;
    const error = new Error(message);
    error.statusCode = response.status;
    throw error;
  }
  return json;
}

async function procoreRequest(path, options = {}) {
  const accessToken = requiredEnv("PROCORE_ACCESS_TOKEN");
  const response = await fetch(`${procoreAPIBaseURL}${path}`, {
    method: options.method || "GET",
    headers: {
      Authorization: `Bearer ${accessToken}`,
      Accept: "application/json",
      ...(options.body ? { "Content-Type": "application/json" } : {}),
      ...options.headers,
    },
    body: options.body ? JSON.stringify(options.body) : undefined,
  });

  const text = await response.text();
  const json = text ? JSON.parse(text) : {};
  if (!response.ok) {
    const message = json.message || json.error_description || json.error || text || `Procore request failed with HTTP ${response.status}.`;
    const error = new Error(message);
    error.statusCode = response.status;
    throw error;
  }
  return json;
}

async function procoreMultipartRequest(path, file, options = {}) {
  const accessToken = requiredEnv("PROCORE_ACCESS_TOKEN");
  const formData = new FormData();
  formData.set("attachment", new Blob([file.data], { type: file.mimeType }), file.fileName || "attachment");

  const response = await fetch(`${procoreAPIBaseURL}${path}`, {
    method: options.method || "POST",
    headers: {
      Authorization: `Bearer ${accessToken}`,
      Accept: "application/json",
      ...options.headers,
    },
    body: formData,
  });

  const text = await response.text();
  const json = text ? JSON.parse(text) : {};
  if (!response.ok) {
    const message = json.message || json.error_description || json.error || text || `Procore upload failed with HTTP ${response.status}.`;
    const error = new Error(message);
    error.statusCode = response.status;
    throw error;
  }
  return json;
}

function asArray(value) {
  if (Array.isArray(value)) return value;
  if (value?.data && Array.isArray(value.data)) return value.data;
  if (value?.items && Array.isArray(value.items)) return value.items;
  if (value?.projects && Array.isArray(value.projects)) return value.projects;
  if (value?.users && Array.isArray(value.users)) return value.users;
  return [];
}

function procoreDate(date) {
  if (!date) return undefined;
  const parsed = new Date(date);
  if (Number.isNaN(parsed.getTime())) return undefined;
  return parsed.toISOString().slice(0, 10);
}

function procoreID(value) {
  if (value == null || value === "") return undefined;
  const numeric = Number(value);
  return Number.isNaN(numeric) ? value : numeric;
}

function compactObject(value) {
  return Object.fromEntries(Object.entries(value).filter(([, entry]) => entry !== undefined && entry !== null && entry !== ""));
}

async function fetchProcoreProjects() {
  const companyID = requiredEnv("PROCORE_COMPANY_ID");
  const response = await procoreRequest(`/rest/v1.0/companies/${encodeURIComponent(companyID)}/projects`);
  return asArray(response).map((project) => ({
    id: String(project.id ?? project.project_id ?? project.procore_project_id ?? ""),
    companyID: String(project.company_id ?? companyID),
    name: project.name ?? project.display_name ?? "Unnamed Procore project",
    code: project.project_number ?? project.code ?? "",
  })).filter((project) => project.id);
}

async function fetchProcoreDirectory(projectID) {
  const response = await procoreRequest(`/rest/v1.0/projects/${encodeURIComponent(projectID)}/users`);
  return asArray(response).map((person) => ({
    id: String(person.id ?? person.user_id ?? ""),
    name: person.name ?? person.full_name ?? [person.first_name, person.last_name].filter(Boolean).join(" ") ?? "Unnamed user",
    role: person.job_title ?? person.title ?? person.role ?? "",
  })).filter((person) => person.id);
}

function procoreRFIBody(body) {
  const rfi = compactObject({
    subject: body.subject,
    question: body.question,
    due_date: procoreDate(body.dueDate),
    manager_id: procoreID(body.rfiManagerProcoreID || env.PROCORE_RFI_MANAGER_ID),
    assignee_ids: (body.assigneeProcoreIDs || []).map(procoreID).filter(Boolean),
    responsible_contractor_name: body.responsibleContractor,
    spec_section: body.specification,
    drawing_number: body.drawing,
    location: body.location,
    cost_code: body.costCode,
    cost_impact: body.costImpact,
    schedule_impact: body.scheduleImpact,
  });

  return { rfi };
}

async function createProcoreRFI(body) {
  const projectID = body.projectID || requiredEnv("PROCORE_PROJECT_ID");
  const response = await procoreRequest(`/rest/v1.0/projects/${encodeURIComponent(projectID)}/rfis`, {
    method: "POST",
    body: procoreRFIBody(body),
  });
  const rfi = response.rfi || response.data?.rfi || response.data || response;
  return {
    id: String(rfi.id ?? rfi.procore_id ?? rfi.procoreID ?? ""),
    number: String(rfi.number ?? rfi.rfi_number ?? rfi.procore_number ?? ""),
  };
}

async function fetchProcoreRFIStatus(projectID, rfiID) {
  const response = await procoreRequest(`/rest/v1.0/projects/${encodeURIComponent(projectID)}/rfis/${encodeURIComponent(rfiID)}`);
  const rfi = response.rfi || response.data?.rfi || response.data || response;
  return {
    status: rfi.status ?? rfi.state ?? "open",
    ball_in_court: rfi.ball_in_court ?? rfi.ballInCourt ?? "",
    response: rfi.response ?? rfi.response_text ?? "",
    response_author: rfi.response_author ?? "",
    responded_at: rfi.responded_at ?? null,
  };
}

async function transcribeWithOpenAI(file) {
  const formData = new FormData();
  formData.set("model", defaultTranscriptionModel);
  formData.set("file", new Blob([file.data], { type: file.mimeType }), file.fileName || "voice-note.m4a");

  const response = await fetch("https://api.openai.com/v1/audio/transcriptions", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${env.OPENAI_API_KEY}`,
    },
    body: formData,
  });

  const text = await response.text();
  const json = text ? JSON.parse(text) : {};
  if (!response.ok) {
    const message = json.error?.message || text || `OpenAI transcription failed with HTTP ${response.status}.`;
    const error = new Error(message);
    error.statusCode = response.status;
    throw error;
  }

  return {
    transcript: json.text || json.transcript || "",
    durationSeconds: 0,
  };
}

function extractionSchema() {
  return {
    type: "object",
    additionalProperties: false,
    properties: {
      fields: {
        type: "array",
        items: {
          type: "object",
          additionalProperties: false,
          properties: {
            key: { type: "string" },
            label: { type: "string" },
            value: { type: "string" },
            source: { type: "string", enum: ["From note", "Procore", "Email", "Obli", "Edited", "Required"] },
            confidence: { type: "number" },
            isRequired: { type: "boolean" },
          },
          required: ["key", "label", "value", "source", "confidence", "isRequired"],
        },
      },
    },
    required: ["fields"],
  };
}

async function extractRFIFieldsWithOpenAI(body) {
  const response = await openAIRequest("/responses", {
    model: defaultExtractionModel,
    input: [
      {
        role: "system",
        content: [
          {
            type: "input_text",
            text: "Extract construction RFI fields from a field transcript. Return only the requested JSON schema. Required fields are subject, question, dueDate, rfiManager, and assignees. Use empty strings when unknown. Use source labels exactly from the enum.",
          },
        ],
      },
      {
        role: "user",
        content: [
          {
            type: "input_text",
            text: JSON.stringify({
              transcript: body.transcript || "",
              projectName: body.projectName || body.project?.name || "",
              projectCode: body.projectCode || body.project?.code || "",
              defaultRFIManager: body.defaultRFIManager || body.project?.defaultRFIManager || "",
            }),
          },
        ],
      },
    ],
    text: {
      format: {
        type: "json_schema",
        name: "rfi_fields",
        strict: true,
        schema: extractionSchema(),
      },
    },
  });

  const outputText = response.output_text ?? response.output?.flatMap((item) => item.content || []).find((content) => content.text)?.text;
  if (!outputText) {
    return { fields: [] };
  }
  return JSON.parse(outputText);
}

async function retrieveContextWithOpenAI(body) {
  const response = await openAIRequest("/responses", {
    model: env.TITLE_MODEL || defaultExtractionModel,
    input: [
      {
        role: "system",
        content: [
          {
            type: "input_text",
            text: "Summarize any likely related Procore context from the transcript. If no real Procore data was provided, say that no Procore context is available yet.",
          },
        ],
      },
      {
        role: "user",
        content: [
          {
            type: "input_text",
            text: JSON.stringify({
              transcript: body.transcript || "",
              projectName: body.projectName || body.project?.name || "",
              projectCode: body.projectCode || body.project?.code || "",
            }),
          },
        ],
      },
    ],
  });

  return {
    summary: response.output_text || "No Procore context is available yet.",
    sourceLabel: "OpenAI · backend",
    relatedRecordID: null,
  };
}

async function route(req, res) {
  const url = new URL(req.url, `http://${req.headers.host || "127.0.0.1"}`);
  const path = url.pathname;

  if (req.method === "GET" && path === "/health") {
    jsonResponse(res, 200, {
      ok: true,
      service: "obli-api",
      mode: procoreEnabled ? "procore" : "mock",
      openAIConfigured: openAIEnabled,
      procoreConfigured: Boolean(env.PROCORE_ACCESS_TOKEN && env.PROCORE_COMPANY_ID && env.PROCORE_PROJECT_ID),
      supabaseConfigured: Boolean(env.SUPABASE_URL && env.SUPABASE_SERVICE_ROLE_KEY),
    });
    return;
  }

  if (req.method === "POST" && path === "/api/procore/oauth/start") {
    const state = createToken();
    oauthStates.set(state, {
      createdAt: new Date().toISOString(),
      expiresAt: new Date(Date.now() + 1000 * 60 * 10).toISOString(),
    });
    jsonResponse(res, 200, {
      authorizationURL: authorizationURLForState(state),
      state,
    });
    return;
  }

  if (req.method === "POST" && path === "/api/procore/oauth/complete") {
    const body = await readJSON(req);
    const callbackURL = new URL(body.callbackURL || "obli://auth/procore/callback?code=mock-code");
    const state = callbackURL.searchParams.get("state");
    if (state && !oauthStates.has(state)) {
      errorResponse(res, 400, "invalid_oauth_state", "OAuth state was not issued by this backend.");
      return;
    }
    if (state) {
      oauthStates.delete(state);
    }
    jsonResponse(res, 200, sessionResponse(createSession()));
    return;
  }

  if (req.method === "GET" && path === "/api/auth/session") {
    const session = requireSession(req, res);
    if (!session) return;
    jsonResponse(res, 200, {
      expiresAt: session.expiresAt,
      isProcoreConnected: true,
      user: session.user,
    });
    return;
  }

  if (req.method === "POST" && path === "/api/auth/refresh") {
    const session = requireSession(req, res);
    if (!session) return;
    sessions.get(hashToken(session.token)).revokedAt = new Date().toISOString();
    jsonResponse(res, 200, sessionResponse(createSession(session.user)));
    return;
  }

  if (req.method === "POST" && path === "/api/auth/signout") {
    const token = bearerToken(req);
    if (token && sessions.has(hashToken(token))) {
      sessions.get(hashToken(token)).revokedAt = new Date().toISOString();
    }
    emptyResponse(res);
    return;
  }

  if (req.method === "GET" && path === "/api/procore/projects") {
    if (!requireSession(req, res)) return;
    if (procoreEnabled) {
      jsonResponse(res, 200, { projects: await fetchProcoreProjects() });
      return;
    }
    jsonResponse(res, 200, { projects: mockProjects });
    return;
  }

  if (req.method === "GET" && path === "/api/procore/directory") {
    if (!requireSession(req, res)) return;
    if (procoreEnabled) {
      const projectID = url.searchParams.get("project_id") || env.PROCORE_PROJECT_ID;
      jsonResponse(res, 200, { people: await fetchProcoreDirectory(projectID) });
      return;
    }
    jsonResponse(res, 200, { people: mockDirectory });
    return;
  }

  if (req.method === "POST" && path === "/api/procore/rfis") {
    if (!requireSession(req, res)) return;
    const body = await readJSON(req);
    const key = idempotencyKey(req, body);
    if (!rfiRecords.has(key)) {
      const createdRFI = procoreEnabled ? await createProcoreRFI(body) : null;
      const number = createdRFI?.number || `RFI-${String(rfiRecords.size + 777).padStart(3, "0")}`;
      rfiRecords.set(key, {
        id: createdRFI?.id || body.procoreID || String(928812 + rfiRecords.size),
        number,
        body,
        createdAt: new Date().toISOString(),
        status: "open",
        notes: [],
      });
    }
    const record = rfiRecords.get(key);
    jsonResponse(res, 200, { rfi: { id: record.id, number: record.number } });
    return;
  }

  const attachmentMatch = path.match(/^\/api\/procore\/rfis\/([^/]+)\/attachments$/);
  if (req.method === "POST" && attachmentMatch) {
    if (!requireSession(req, res)) return;
    const body = await readBody(req);
    const key = req.headers["idempotency-key"] || createToken();
    if (!attachmentRecords.has(key)) {
      const file = multipartFileFromRequest(req, body, "attachment");
      const uploaded = procoreEnabled
        ? await procoreMultipartRequest(
            `/rest/v1.0/projects/${encodeURIComponent(url.searchParams.get("project_id") || env.PROCORE_PROJECT_ID)}/rfis/${encodeURIComponent(attachmentMatch[1])}/attachments`,
            file,
          )
        : null;
      attachmentRecords.set(key, {
        id: String(uploaded?.id ?? uploaded?.attachment?.id ?? uploaded?.data?.attachment?.id ?? `ATT-${String(attachmentRecords.size + 777).padStart(3, "0")}`),
        rfiID: attachmentMatch[1],
        fileName: file.fileName || extractMultipartFilename(req, body),
        byteLength: body.length,
        createdAt: new Date().toISOString(),
      });
    }
    jsonResponse(res, 200, {
      data: {
        attachment: {
          id: attachmentRecords.get(key).id,
        },
      },
    });
    return;
  }

  const statusMatch = path.match(/^\/api\/procore\/rfis\/([^/]+)\/status$/);
  if (req.method === "GET" && statusMatch) {
    if (!requireSession(req, res)) return;
    if (procoreEnabled) {
      const projectID = url.searchParams.get("project_id") || env.PROCORE_PROJECT_ID;
      jsonResponse(res, 200, { data: await fetchProcoreRFIStatus(projectID, statusMatch[1]) });
      return;
    }
    jsonResponse(res, 200, {
      data: {
        status: env.OBLI_MOCK_RFI_STATUS || "open",
        ball_in_court: env.OBLI_MOCK_ASSIGNEE || "Elena Voss",
        response: env.OBLI_MOCK_RFI_RESPONSE || "",
        response_author: env.OBLI_MOCK_RESPONSE_AUTHOR || "",
        responded_at: env.OBLI_MOCK_RESPONDED_AT || null,
      },
    });
    return;
  }

  const rfiPatchMatch = path.match(/^\/api\/procore\/rfis\/([^/]+)$/);
  if (req.method === "PATCH" && rfiPatchMatch) {
    if (!requireSession(req, res)) return;
    const body = await readJSON(req);
    const key = req.headers["idempotency-key"] || createToken();
    if (!noteRecords.has(key)) {
      noteRecords.set(key, {
        rfiID: rfiPatchMatch[1],
        note: body.note || body.loggedNote || "",
        updateType: body.updateType || "field_note",
        createdAt: new Date().toISOString(),
      });
    }
    jsonResponse(res, 200, { ok: true });
    return;
  }

  if (req.method === "POST" && path === "/api/rfi/extract") {
    const body = await readJSON(req);
    if (openAIEnabled) {
      jsonResponse(res, 200, await extractRFIFieldsWithOpenAI(body));
      return;
    }

    jsonResponse(res, 200, {
      fields: [
        {
          key: "subject",
          label: "Subject",
          value: body.transcript ? "Field issue from voice note" : "",
          source: "From note",
          confidence: 0.72,
          isRequired: true,
        },
        {
          key: "question",
          label: "Question",
          value: body.transcript || "Please review the field issue.",
          source: "Obli",
          confidence: 0.68,
          isRequired: true,
        },
      ],
    });
    return;
  }

  if (req.method === "POST" && path === "/api/procore/context") {
    const body = await readJSON(req);
    if (openAIEnabled) {
      jsonResponse(res, 200, await retrieveContextWithOpenAI(body));
      return;
    }

    jsonResponse(res, 200, {
      summary: "No conflicting Procore context found in mock mode.",
      sourceLabel: "Mock Procore context",
      relatedRecordID: null,
    });
    return;
  }

  if (req.method === "POST" && path === "/api/transcriptions") {
    const body = await readBody(req);
    if (openAIEnabled) {
      const file = multipartFileFromRequest(req, body, "voice-note.m4a");
      jsonResponse(res, 200, await transcribeWithOpenAI(file));
      return;
    }

    jsonResponse(res, 200, {
      transcript: "North stair landing rebar conflicts with the embed plate. Please confirm direction before the pour.",
      durationSeconds: 37,
    });
    return;
  }

  errorResponse(res, 404, "not_found", `No route for ${req.method} ${path}.`);
}

const server = http.createServer(async (req, res) => {
  try {
    await route(req, res);
  } catch (error) {
    errorResponse(res, error.statusCode || 500, "server_error", error.message || "Unexpected backend error.");
  }
});

server.listen(port, "127.0.0.1", () => {
  console.log(`Obli API listening on http://127.0.0.1:${port} (${procoreEnabled ? "procore" : "mock"} mode)`);
});
