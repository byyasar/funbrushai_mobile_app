-- FunBrushBoxApp - Cihazlar ve 8 Haneli Parola Tablosu
-- Supabase SQL Editor'de çalıştırarak tabloyu oluşturabilirsiniz.

create table if not exists public.cihazlar (
  cihaz_id text primary key,
  parola text not null check (char_length(parola) = 8),
  email text not null,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

alter table public.cihazlar
  add column if not exists email text;

-- Aynı e-posta adresiyle birden fazla cihaz kaydını veritabanı seviyesinde engelle
create unique index if not exists cihazlar_email_unique_idx
  on public.cihazlar (lower(btrim(email)))
  where email is not null and btrim(email) <> '';

-- Mevcut proje mimarisi (anon key + cihaz_id) ile uyumlu erişim politikası
alter table public.cihazlar enable row level security;

drop policy if exists "Allow anon access to cihazlar" on public.cihazlar;
create policy "Allow anon access to cihazlar"
  on public.cihazlar
  for all
  using (true)
  with check (true);
