-- FunBrushBoxApp - Supabase RLS ve Parola Güvenliği Sertleştirme Migration'ı
-- Supabase SQL Editor'de çalıştırın.
-- NOT: Bu script tüm public tablolar için RLS'i zorunlu kılar,
-- açık `using (true)` politikalarını kaldırır ve cihaz bazlı erişim izolasyonu uygular.

create extension if not exists pgcrypto;

-- 1. Tüm public tablolarda RLS'i etkinleştir
alter table if exists public.cihazlar enable row level security;
alter table if exists public.dis_fircalari enable row level security;
alter table if exists public.fircalama_kayitlari enable row level security;
alter table if exists public.dis_randevulari enable row level security;

-- 2. Parola hash sütunu ekle (mevcut düz metin parolaları bcrypt ile hash'le)
alter table if exists public.cihazlar
  add column if not exists parola_hash text;

update public.cihazlar
set parola_hash = crypt(parola, gen_salt('bf', 10))
where parola_hash is null and parola is not null;

-- 3. Yardımcı fonksiyon: İstek başlığındaki (x-device-id) cihaz kimliğini oku
create or replace function public.request_device_id()
returns text
language sql
stable
as $$
  select nullif(trim(coalesce(current_setting('request.headers', true)::json->>'x-device-id', '')), '');
$$;

-- 4. public.cihazlar: anon rolüne doğrudan SELECT/DELETE iznini kapat
-- Kimlik doğrulama yalnızca SECURITY DEFINER RPC fonksiyonları veya Edge Function üzerinden yapılmalı.
drop policy if exists "Allow anon access to cihazlar" on public.cihazlar;
drop policy if exists "cihazlar_no_direct_anon_select" on public.cihazlar;
create policy "cihazlar_own_device_only"
  on public.cihazlar
  for select
  using (cihaz_id = public.request_device_id());

-- Güvenli cihaz doğrulama RPC'si (parolayı istemciye dönmez)
create or replace function public.verify_device_credentials(p_cihaz_id text, p_parola text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hash text;
  v_plain text;
begin
  select parola_hash, parola
  into v_hash, v_plain
  from public.cihazlar
  where cihaz_id = trim(p_cihaz_id);

  if not found then
    return 'not_registered';
  end if;

  if v_hash is not null and v_hash = crypt(trim(p_parola), v_hash) then
    return 'verified';
  end if;

  if v_hash is null and v_plain = trim(p_parola) then
    return 'verified';
  end if;

  return 'wrong_password';
end;
$$;

-- 5. public.dis_randevulari: yalnızca ilgili cihazın satırlarına erişim
drop policy if exists "Allow anon access to dis_randevulari" on public.dis_randevulari;
drop policy if exists "dis_randevulari_device_isolation" on public.dis_randevulari;
create policy "dis_randevulari_device_isolation"
  on public.dis_randevulari
  for all
  using (cihaz_id = public.request_device_id())
  with check (cihaz_id = public.request_device_id());

-- 6. public.dis_fircalari: yalnızca ilgili cihazın satırlarına erişim
drop policy if exists "Allow anon access to dis_fircalari" on public.dis_fircalari;
drop policy if exists "dis_fircalari_device_isolation" on public.dis_fircalari;
create policy "dis_fircalari_device_isolation"
  on public.dis_fircalari
  for all
  using (cihaz_id = public.request_device_id())
  with check (cihaz_id = public.request_device_id());

-- 7. public.fircalama_kayitlari: yalnızca ilgili cihazın satırlarına erişim
drop policy if exists "Allow anon access to fircalama_kayitlari" on public.fircalama_kayitlari;
drop policy if exists "fircalama_kayitlari_device_isolation" on public.fircalama_kayitlari;
create policy "fircalama_kayitlari_device_isolation"
  on public.fircalama_kayitlari
  for all
  using (cihaz_id = public.request_device_id())
  with check (cihaz_id = public.request_device_id());

-- 8. Güvenli cihaz kayıt RPC'si (parolayı sunucuda bcrypt ile hash'ler)
create or replace function public.register_device_secure(
  p_cihaz_id text,
  p_parola text,
  p_email text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id text := trim(p_cihaz_id);
  v_pass text := trim(p_parola);
  v_email text := lower(trim(p_email));
begin
  if char_length(v_id) = 0 or char_length(v_pass) <> 8 or char_length(v_email) = 0 then
    raise exception 'Gecersiz kayit parametreleri';
  end if;

  insert into public.cihazlar (cihaz_id, parola, parola_hash, email)
  values (v_id, v_pass, crypt(v_pass, gen_salt('bf', 10)), v_email);
end;
$$;

-- 9. Storage (brush_avatars) deposunu private yap ve cihaz bazlı erişimle sınırla
update storage.buckets
set public = false
where id = 'brush_avatars';

drop policy if exists "brush_avatars_device_read" on storage.objects;
create policy "brush_avatars_device_read"
  on storage.objects
  for select
  using (
    bucket_id = 'brush_avatars'
    and (storage.foldername(name))[1] = public.request_device_id()
  );

drop policy if exists "brush_avatars_device_write" on storage.objects;
create policy "brush_avatars_device_write"
  on storage.objects
  for insert
  with check (
    bucket_id = 'brush_avatars'
    and (storage.foldername(name))[1] = public.request_device_id()
  );

-- 9. Parola sıfırlama / erişim denetim log tablosu (rate-limit ve olay kaydı için)
create table if not exists public.security_audit_logs (
  id bigserial primary key,
  event_type text not null,
  cihaz_id text,
  ip_address text,
  status text not null,
  detail text,
  created_at timestamptz not null default now()
);

create index if not exists idx_security_audit_logs_lookup
  on public.security_audit_logs (event_type, cihaz_id, created_at desc);

alter table public.security_audit_logs enable row level security;
-- İstemcilerin (anon) audit loglarını doğrudan okumasını veya silmesini engelle (yalnızca service_role erişir)
