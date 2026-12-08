-- FunBrushBoxApp - dis_fircalari tablosuna kullanıcı bazlı maskot görünürlüğü ekleme
alter table public.dis_fircalari
  add column if not exists maskot_goster boolean default true;
