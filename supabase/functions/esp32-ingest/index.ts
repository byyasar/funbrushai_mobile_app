// FunBrushBoxApp - ESP32 Fırçalama Verisi Kayıt Endpoint'i (Supabase Edge Function)
// Endpoint: POST https://<project-ref>.supabase.co/functions/v1/esp32-ingest
// Header:   x-device-token: <cihaza_ozel_token> (veya geçiş dönemi için x-device-secret)
// Body:     { "cihaz_id": "Cihaz1", "firca_id": "Firca1", "sure": 120, "tarih": "16.12.2026", "saat": "19:30:00" }

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-device-token, x-device-secret",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(payload: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

async function sha256Hex(input: string): Promise<string> {
  const data = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function constantTimeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Yalnızca POST isteği desteklenir." }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const sharedFallbackSecret = (Deno.env.get("ESP32_INGEST_SECRET") ?? "").trim();

  if (!supabaseUrl || !serviceRoleKey) {
    return jsonResponse({ error: "Sunucu Supabase yapılandırması eksik." }, 500);
  }

  let body: Record<string, unknown>;
  try {
    const parsed = await req.json();
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
      return jsonResponse({ error: "Geçersiz JSON gövdesi." }, 400);
    }
    body = parsed as Record<string, unknown>;
  } catch {
    return jsonResponse({ error: "JSON gövdesi ayrıştırılamadı." }, 400);
  }

  const cihazId = String(body.cihaz_id ?? "").trim();
  const fircaId = String(body.firca_id ?? "").trim();
  const sureRaw = body.sure;
  const tarih = body.tarih != null ? String(body.tarih).trim() : null;
  const saat = body.saat != null ? String(body.saat).trim() : null;
  const createdAtRaw = body.created_at != null ? String(body.created_at).trim() : null;

  if (!cihazId || cihazId.length > 64) {
    return jsonResponse({ error: "Geçerli bir cihaz_id zorunludur." }, 400);
  }
  if (!fircaId || fircaId.length > 64) {
    return jsonResponse({ error: "Geçerli bir firca_id zorunludur." }, 400);
  }

  const sureNum = Number(sureRaw);
  if (!Number.isFinite(sureNum) || !Number.isInteger(sureNum) || sureNum < 1 || sureNum > 1800) {
    return jsonResponse(
      { error: "sure alanı 1 ile 1800 arasında bir tam sayı (saniye) olmalıdır." },
      400,
    );
  }

  let createdAtIso: string | undefined;
  if (createdAtRaw) {
    const parsedDate = new Date(createdAtRaw);
    if (Number.isNaN(parsedDate.getTime())) {
      return jsonResponse({ error: "created_at geçerli bir ISO-8601 tarih formatında olmalıdır." }, 400);
    }
    createdAtIso = parsedDate.toISOString();
  }

  const providedToken = (
    req.headers.get("x-device-token") ??
    req.headers.get("x-device-secret") ??
    ""
  ).trim();

  if (!providedToken) {
    return jsonResponse({ error: "x-device-token başlığı zorunludur." }, 401);
  }

  const supabase = createClient(supabaseUrl, serviceRoleKey);
  const clientIp =
    req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";

  const writeAuditLog = async (status: string, detail?: string) => {
    try {
      await supabase.from("security_audit_logs").insert({
        event_type: "esp32_ingest",
        cihaz_id: cihazId,
        ip_address: clientIp,
        status,
        detail: detail ?? null,
      });
    } catch {
      // Audit log hatası ana akışı bozmamalı
    }
  };

  // Basit rate-limit: son 15 dakikada aynı cihaz için 10+ başarısız kimlik doğrulama
  try {
    const sinceIso = new Date(Date.now() - 15 * 60 * 1000).toISOString();
    const { count } = await supabase
      .from("security_audit_logs")
      .select("id", { count: "exact", head: true })
      .eq("event_type", "esp32_ingest")
      .eq("cihaz_id", cihazId)
      .eq("status", "auth_failed")
      .gte("created_at", sinceIso);

    if ((count ?? 0) >= 10) {
      await writeAuditLog("rate_limited", "15 dk içinde 10+ hatalı token denemesi");
      return jsonResponse(
        { error: "Çok fazla hatalı deneme. Lütfen 15 dakika sonra tekrar deneyin." },
        429,
      );
    }
  } catch {
    // Rate-limit kontrolü başarısız olursa devam et
  }

  // Cihazı ve sahibini (user_id) bul
  const { data: device, error: deviceErr } = await supabase
    .from("cihazlar")
    .select("cihaz_id, user_id, device_token_hash")
    .eq("cihaz_id", cihazId)
    .maybeSingle();

  if (deviceErr) {
    await writeAuditLog("db_error", deviceErr.message);
    return jsonResponse({ error: "Cihaz doğrulaması sırasında sunucu hatası." }, 500);
  }

  if (!device) {
    await writeAuditLog("auth_failed", "cihaz_not_found");
    return jsonResponse({ error: "Geçersiz cihaz kimliği veya token." }, 401);
  }

  // Kimlik doğrulama: cihazın kendi token hash'i varsa sadece o geçerlidir
  let authenticated = false;
  if (device.device_token_hash) {
    const incomingHash = await sha256Hex(providedToken);
    authenticated = constantTimeEqual(
      incomingHash.toLowerCase(),
      String(device.device_token_hash).trim().toLowerCase(),
    );
  } else if (sharedFallbackSecret) {
    authenticated = constantTimeEqual(providedToken, sharedFallbackSecret);
  }

  if (!authenticated) {
    await writeAuditLog("auth_failed", "invalid_token");
    return jsonResponse({ error: "Geçersiz cihaz kimliği veya token." }, 401);
  }

  const insertPayload: Record<string, unknown> = {
    cihaz_id: cihazId,
    firca_id: fircaId,
    sure: String(sureNum),
    user_id: device.user_id ?? null,
    ...(tarih ? { tarih } : {}),
    ...(saat ? { saat } : {}),
    ...(createdAtIso ? { created_at: createdAtIso } : {}),
  };

  const { data: inserted, error: insertErr } = await supabase
    .from("fircalama_kayitlari")
    .insert(insertPayload)
    .select("id, created_at, cihaz_id, firca_id, sure, user_id")
    .single();

  if (insertErr) {
    await writeAuditLog("insert_error", insertErr.message);
    return jsonResponse(
      { error: "Fırçalama kaydı eklenemedi.", detail: insertErr.message },
      500,
    );
  }

  return jsonResponse(
    {
      status: "ok",
      record: {
        id: inserted.id,
        created_at: inserted.created_at,
        cihaz_id: inserted.cihaz_id,
        firca_id: inserted.firca_id,
        sure: inserted.sure,
        paired: inserted.user_id !== null,
      },
      ...(inserted.user_id === null
        ? { warning: "Cihaz henüz bir mobil kullanıcı hesabıyla (user_id) eşleştirilmemiş." }
        : {}),
    },
    201,
  );
});
