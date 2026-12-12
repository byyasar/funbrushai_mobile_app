-- FunBrushBoxApp - Tam Supabase Auth (auth.uid()) RLS ve Private Storage Migration'ı
-- Supabase Dashboard -> SQL Editor'de çalıştırın.
-- Ön koşul: Authentication -> Providers -> Email sağlayıcısı aktif olmalıdır.

-- 1. Tüm public tablolarda RLS'i etkinleştir
alter table if exists public.cihazlar enable row level security;
alter table if exists public.dis_fircalari enable row level security;
alter table if exists public.fircalama_kayitlari enable row level security;
alter table if exists public.dis_randevulari enable row level security;

-- 2. Her tabloya auth.users(id) referanslı user_id sütunu ekle
alter table if exists public.cihazlar
  add column if not exists user_id uuid references auth.users(id) on delete cascade default auth.uid();

alter table if exists public.dis_fircalari
  add column if not exists user_id uuid references auth.users(id) on delete cascade default auth.uid();

alter table if exists public.fircalama_kayitlari
  add column if not exists user_id uuid references auth.users(id) on delete cascade default auth.uid();

alter table if exists public.dis_randevulari
  add column if not exists user_id uuid references auth.users(id) on delete cascade default auth.uid();

-- 3. Düz metin parola ve eski RPC/header kalıntılarını temizle
alter table if exists public.cihazlar
  drop column if exists parola,
  drop column if exists parola_hash;

drop function if exists public.verify_device_credentials(text, text);
drop function if exists public.register_device_secure(text, text, text);
drop function if exists public.request_device_id();

-- 4. Performans indeksleri
create index if not exists idx_cihazlar_user_id on public.cihazlar (user_id);
create index if not exists idx_dis_fircalari_user_id on public.dis_fircalari (user_id, cihaz_id);
create index if not exists idx_fircalama_kayitlari_user_id on public.fircalama_kayitlari (user_id, cihaz_id);
create index if not exists idx_dis_randevulari_user_id on public.dis_randevulari (user_id, cihaz_id);

-- 5. Eski zayıf/açık politikaları kaldır ve yalnızca authenticated + auth.uid() = user_id uygula
-- 5a. public.cihazlar
drop policy if exists "Allow anon access to cihazlar" on public.cihazlar;
drop policy if exists "cihazlar_no_direct_anon_select" on public.cihazlar;
drop policy if exists "cihazlar_own_device_only" on public.cihazlar;
drop policy if exists "cihazlar_auth_uid_isolation" on public.cihazlar;
create policy "cihazlar_auth_uid_isolation"
  on public.cihazlar
  for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 5b. public.dis_fircalari
drop policy if exists "Allow anon access to dis_fircalari" on public.dis_fircalari;
drop policy if exists "dis_fircalari_device_isolation" on public.dis_fircalari;
drop policy if exists "dis_fircalari_auth_uid_isolation" on public.dis_fircalari;
create policy "dis_fircalari_auth_uid_isolation"
  on public.dis_fircalari
  for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 5c. public.fircalama_kayitlari
drop policy if exists "Allow anon access to fircalama_kayitlari" on public.fircalama_kayitlari;
drop policy if exists "fircalama_kayitlari_device_isolation" on public.fircalama_kayitlari;
drop policy if exists "fircalama_kayitlari_auth_uid_isolation" on public.fircalama_kayitlari;
create policy "fircalama_kayitlari_auth_uid_isolation"
  on public.fircalama_kayitlari
  for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 5d. public.dis_randevulari
drop policy if exists "Allow anon access to dis_randevulari" on public.dis_randevulari;
drop policy if exists "dis_randevulari_device_isolation" on public.dis_randevulari;
drop policy if exists "dis_randevulari_auth_uid_isolation" on public.dis_randevulari;
create policy "dis_randevulari_auth_uid_isolation"
  on public.dis_randevulari
  for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 6. Storage: brush_avatars deposunu private yap ve auth.uid() klasör izolasyonu uygula
update storage.buckets
set public = false
where id = 'brush_avatars';

drop policy if exists "brush_avatars_device_read" on storage.objects;
drop policy if exists "brush_avatars_device_write" on storage.objects;
drop policy if exists "brush_avatars_auth_read" on storage.objects;
drop policy if exists "brush_avatars_auth_write" on storage.objects;
drop policy if exists "brush_avatars_auth_delete" on storage.objects;

create policy "brush_avatars_auth_read"
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'brush_avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "brush_avatars_auth_write"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'brush_avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "brush_avatars_auth_delete"
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'brush_avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- 7. (Opsiyonel) Temiz başlangıç için sahipsiz eski test kayıtlarını silmek isterseniz:
-- delete from public.fircalama_kayitlari where user_id is null;
-- delete from public.dis_randevulari where user_id is null;
-- delete from public.dis_fircalari where user_id is null;
-- delete from public.cihazlar where user_id is null;
