// FunBrushBoxApp - Cihaz Parolası Hatırlatma (Supabase Edge Function)
// Deploy:
//   supabase functions deploy send-device-password
// Secrets:
//   supabase secrets set RESEND_API_KEY=re_xxxxxxxxx
//   supabase secrets set RESEND_FROM_EMAIL="FunBrush AI <noreply@yourdomain.com>"

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const body = await req.json();
    const deviceId = String(body?.cihaz_id ?? "").trim();
    const email = String(body?.email ?? "").trim().toLowerCase();

    if (!deviceId || !email) {
      return new Response(
        JSON.stringify({ error: "Cihaz ID ve e-posta adresi zorunludur." }),
        {
          status: 400,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    const resendApiKey = Deno.env.get("RESEND_API_KEY") ?? "";
    const fromEmail =
      Deno.env.get("RESEND_FROM_EMAIL") ?? "FunBrush AI <onboarding@resend.dev>";

    if (!supabaseUrl || !serviceRoleKey) {
      return new Response(
        JSON.stringify({ error: "Sunucu Supabase yapılandırması eksik." }),
        {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    if (!resendApiKey) {
      return new Response(
        JSON.stringify({
          error:
            "RESEND_API_KEY tanımlı değil. Lütfen Supabase Edge Function secrets ayarından ekleyin.",
        }),
        {
          status: 500,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    const supabase = createClient(supabaseUrl, serviceRoleKey);
    const clientIp =
      req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";

    const writeAuditLog = async (status: string, detail?: string) => {
      try {
        await supabase.from("security_audit_logs").insert({
          event_type: "password_reminder",
          cihaz_id: deviceId,
          ip_address: clientIp,
          status,
          detail: detail ?? null,
        });
      } catch {
        // Tablo henüz oluşturulmamışsa ana akışı kesme
      }
    };

    // Basit rate-limit: son 15 dakikada aynı cihaz için en fazla 3 talep
    try {
      const sinceIso = new Date(Date.now() - 15 * 60 * 1000).toISOString();
      const { count } = await supabase
        .from("security_audit_logs")
        .select("id", { count: "exact", head: true })
        .eq("event_type", "password_reminder")
        .eq("cihaz_id", deviceId)
        .gte("created_at", sinceIso);

      if ((count ?? 0) >= 3) {
        await writeAuditLog("rate_limited", "15 dakika icinde 3+ talep");
        return new Response(
          JSON.stringify({
            error: "Çok fazla istek gönderildi. Lütfen 15 dakika sonra tekrar deneyin.",
          }),
          {
            status: 429,
            headers: { ...corsHeaders, "Content-Type": "application/json" },
          }
        );
      }
    } catch {
      // security_audit_logs tablosu henüz yoksa devam et
    }

    const { data, error } = await supabase
      .from("cihazlar")
      .select("cihaz_id, parola, email")
      .eq("cihaz_id", deviceId)
      .maybeSingle();

    if (error) {
      await writeAuditLog("db_error", error.message);
      return new Response(JSON.stringify({ error: "Sunucu hatası oluştu." }), {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const savedEmail = String(data?.email ?? "").trim().toLowerCase();
    // Cihaz/e-posta varlığını ifşa etmemek için tek tip hata yanıtı
    if (!data || !savedEmail || savedEmail !== email) {
      await writeAuditLog("auth_failed", "device_or_email_mismatch");
      return new Response(
        JSON.stringify({
          error: "Cihaz ID veya e-posta bilgileri doğrulanamadı.",
        }),
        {
          status: 403,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    const password = String(data.parola ?? "").trim();

    const resendResp = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${resendApiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        from: fromEmail,
        to: [savedEmail],
        subject: `FunBrush AI - ${deviceId} Cihaz Parolanız`,
        html: `
          <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; max-width: 480px; margin: 0 auto; padding: 24px; border: 1px solid #e5e7eb; border-radius: 16px;">
            <h2 style="color: #2563EB; margin-top: 0;">FunBrush AI Cihaz Parolası</h2>
            <p style="color: #374151; font-size: 14px; line-height: 1.6;">
              <strong>${deviceId}</strong> cihazı için parola hatırlatma talebinde bulundunuz.
            </p>
            <div style="background: #EFF6FF; border: 1px solid #BFDBFE; border-radius: 12px; padding: 16px; text-align: center; margin: 20px 0;">
              <div style="font-size: 12px; color: #6B7280; margin-bottom: 6px;">8 Haneli Cihaz Parolanız</div>
              <div style="font-size: 28px; font-weight: 800; letter-spacing: 6px; color: #1D4ED8;">${password}</div>
            </div>
            <p style="color: #6B7280; font-size: 12px;">
              Bu talebi siz yapmadıysanız bu e-postayı dikkate almayabilirsiniz.
            </p>
          </div>
        `,
      }),
    });

    if (!resendResp.ok) {
      const errText = await resendResp.text();
      await writeAuditLog("email_failed", errText);
      return new Response(
        JSON.stringify({ error: `E-posta gönderilemedi: ${errText}` }),
        {
          status: 502,
          headers: { ...corsHeaders, "Content-Type": "application/json" },
        }
      );
    }

    await writeAuditLog("email_sent", "ok");
    return new Response(
      JSON.stringify({
        success: true,
        message: `Parolanız ${savedEmail} adresine gönderildi.`,
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: String(err) }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});
