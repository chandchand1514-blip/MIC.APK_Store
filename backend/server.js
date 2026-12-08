import express from "express";
import cors from "cors";
import multer from "multer";
import rateLimit from "express-rate-limit";
import { createClient } from "@supabase/supabase-js";
import crypto from "node:crypto";

const required = ["SUPABASE_URL", "SUPABASE_SERVICE_ROLE_KEY", "ADMIN_API_TOKEN"];
for (const key of required) {
  if (!process.env[key]) {
    console.error(`Missing required environment variable: ${key}`);
    process.exit(1);
  }
}

const app = express();
const port = Number(process.env.PORT || 10000);
const bucket = process.env.SUPABASE_BUCKET || "MIC APK STORE";
const supabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_SERVICE_ROLE_KEY, {
  auth: { persistSession: false, autoRefreshToken: false }
});

const allowedOrigins = (process.env.CORS_ORIGINS || "https://mic-apk-store.onrender.com")
  .split(",").map(v => v.trim()).filter(Boolean);
app.use(cors({
  origin(origin, callback) {
    if (!origin || allowedOrigins.includes(origin)) return callback(null, true);
    return callback(new Error("Origin not allowed"));
  }
}));
app.use(express.json({ limit: "1mb" }));
app.use(rateLimit({ windowMs: 60_000, limit: 120, standardHeaders: true, legacyHeaders: false }));

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 50 * 1024 * 1024, files: 1 },
  fileFilter(_req, file, cb) {
    if (!file.originalname.toLowerCase().endsWith(".apk")) return cb(new Error("Only .apk files are accepted"));
    cb(null, true);
  }
});

function requireAdmin(req, res, next) {
  const supplied = req.get("x-admin-token") || "";
  const expected = process.env.ADMIN_API_TOKEN || "";
  const a = Buffer.from(supplied);
  const b = Buffer.from(expected);
  if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
    return res.status(401).json({ error: "Unauthorized" });
  }
  next();
}

app.get("/health", (_req, res) => res.json({ ok: true, service: "MIC APK STORE API" }));

app.get("/api/apps", async (_req, res) => {
  const { data, error } = await supabase.from("apps")
    .select("id,name,developer,category,version,description,icon_url,apk_path,created_at")
    .eq("status", "approved").order("created_at", { ascending: false });
  if (error) return res.status(500).json({ error: "Could not load apps" });
  const rows = (data || []).map(item => ({
    ...item,
    download_url: item.apk_path ? supabase.storage.from(bucket).getPublicUrl(item.apk_path).data.publicUrl : null
  }));
  res.json({ apps: rows });
});

app.post("/api/submissions", upload.single("apk"), async (req, res) => {
  if (!req.file) return res.status(400).json({ error: "APK file is required" });
  const { name, developer, category, version, description } = req.body;
  if (!name || !String(name).trim()) return res.status(400).json({ error: "App name is required" });

  const safeName = req.file.originalname.replace(/[^a-zA-Z0-9._-]/g, "_");
  const objectPath = `pending/${Date.now()}-${crypto.randomUUID()}-${safeName}`;
  const { error: storageError } = await supabase.storage.from(bucket).upload(objectPath, req.file.buffer, {
    contentType: "application/vnd.android.package-archive",
    upsert: false
  });
  if (storageError) return res.status(400).json({ error: "APK upload failed. Check bucket size limit and storage settings." });

  const { data, error } = await supabase.from("apps").insert({
    name: String(name).trim(),
    developer: developer || "",
    category: category || "Tools",
    version: version || "",
    description: description || "",
    apk_path: objectPath,
    status: "pending"
  }).select("id,name,status").single();

  if (error) {
    await supabase.storage.from(bucket).remove([objectPath]);
    return res.status(500).json({ error: "Could not save submission. Check the apps table." });
  }
  res.status(201).json({ submission: data, message: "Submitted for admin review" });
});

app.patch("/api/admin/apps/:id/status", requireAdmin, async (req, res) => {
  const status = req.body?.status;
  if (!["approved", "rejected"].includes(status)) return res.status(400).json({ error: "Status must be approved or rejected" });
  const { data, error } = await supabase.from("apps").update({ status }).eq("id", req.params.id)
    .select("id,name,status,apk_path").single();
  if (error) return res.status(400).json({ error: "Could not update app status" });
  res.json({ app: data });
});

app.get("/api/admin/apps", requireAdmin, async (_req, res) => {
  const { data, error } = await supabase.from("apps").select("*").order("created_at", { ascending: false });
  if (error) return res.status(500).json({ error: "Could not load submissions" });
  res.json({ apps: data || [] });
});

app.use((err, _req, res, _next) => {
  const status = err instanceof multer.MulterError ? 400 : 400;
  res.status(status).json({ error: err.message || "Request failed" });
});

app.listen(port, "0.0.0.0", () => console.log(`MIC APK STORE API listening on ${port}`));
