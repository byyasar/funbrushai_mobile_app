-- FunBrushBoxApp - dis_fircalari tablosuna Ebeveyn / Çocuk rolü ekleme
alter table public.dis_fircalari
  add column if not exists rol text check (rol in ('ebeveyn', 'cocuk'));
