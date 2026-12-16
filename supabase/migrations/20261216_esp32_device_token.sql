-- FunBrushBoxApp - ESP32 Cihaz Kimlik Doğrulama Token Desteği
-- Her ESP32 cihazı için düz metin token yalnızca cihaz tarafında tutulur;
-- veritabanında yalnızca SHA-256 hex özeti (device_token_hash) saklanır.

alter table public.cihazlar
  add column if not exists device_token_hash text,
  add column if not exists device_token_rotated_at timestamptz;

-- Kısmi indeks: yalnızca token tanımlı cihazlarda hızlı doğrulama
create index if not exists idx_cihazlar_device_token_hash
  on public.cihazlar (device_token_hash)
  where device_token_hash is not null;

comment on column public.cihazlar.device_token_hash is
  'ESP32 x-device-token değerinin küçük harfli SHA-256 hex özeti.';
