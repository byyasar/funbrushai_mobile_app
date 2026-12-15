-- auth.users kayıt veya e-posta onayı sonrası public.cihazlar tablosuna otomatik ekleyen trigger
-- (Hiçbir mevcut satırı silmez; yalnızca parola NOT NULL kısıtını kaldırır ve yeni kullanıcılar için cihaz kaydı ekler.)

alter table if exists public.cihazlar
  alter column parola drop not null;

create or replace function public.sync_auth_user_to_cihazlar()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_email text := lower(btrim(coalesce(new.email, '')));
  v_device text := btrim(coalesce(new.raw_user_meta_data->>'device_id', ''));
begin
  if v_email = '' then
    return new;
  end if;

  if v_device = '' then
    v_device := 'Cihaz_' || left(new.id::text, 8);
  end if;

  -- Kullanıcıya ait kayıt zaten varsa tekrar ekleme
  if exists (select 1 from public.cihazlar where user_id = new.id) then
    return new;
  end if;

  -- Aynı cihaz_id zaten kullanılıyorsa çakışmasız ekle
  if exists (select 1 from public.cihazlar where cihaz_id = v_device) then
    v_device := v_device || '_' || left(new.id::text, 4);
  end if;

  insert into public.cihazlar (cihaz_id, user_id, email)
  values (v_device, new.id, v_email)
  on conflict do nothing;

  return new;
exception when others then
  raise warning 'sync_auth_user_to_cihazlar error: %', sqlerrm;
  return new;
end;
$$;

drop trigger if exists trg_sync_auth_user_to_cihazlar on auth.users;
create trigger trg_sync_auth_user_to_cihazlar
after insert or update of email_confirmed_at on auth.users
for each row
execute function public.sync_auth_user_to_cihazlar();
