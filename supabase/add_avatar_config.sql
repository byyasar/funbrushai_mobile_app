-- FunBrushBoxApp - dis_fircalari tablosuna avatar düzenleyici konfigürasyonu (JSONB) ekleme
alter table public.dis_fircalari
  add column if not exists avatar_config jsonb;
