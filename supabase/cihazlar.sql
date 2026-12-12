-- FunBrushBoxApp - Cihazlar ve 8 Haneli Parola Tablosu
-- Supabase SQL Editor'de çalıştırarak tabloyu oluşturabilirsiniz.

create table if not exists public.cihazlar (
  cihaz_id text primary key,
  user_id uuid references auth.users(id) on delete cascade default auth.uid(),
  email text not null,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

alter table public.cihazlar
  add column if not exists email text;

alter table public.cihazlar
  add column if not exists user_id uuid references auth.users(id) on delete cascade default auth.uid();

-- Aynı e-posta adresiyle birden fazla cihaz kaydını veritabanı seviyesinde engelle
create unique index if not exists cihazlar_email_unique_idx
  on public.cihazlar (lower(btrim(email)))
  where email is not null and btrim(email) <> '';

-- Supabase Auth (auth.uid()) tabanlı erişim politikası
alter table public.cihazlar enable row level security;

drop policy if exists "Allow anon access to cihazlar" on public.cihazlar;
drop policy if exists "cihazlar_auth_uid_isolation" on public.cihazlar;
create policy "cihazlar_auth_uid_isolation"
  on public.cihazlar
  for all
  to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
