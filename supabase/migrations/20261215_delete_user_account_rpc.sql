-- Apple App Store Guideline 5.1.1(v) — Uygulama İçi Hesap Silme RPC Fonksiyonu
-- Oturumu açık kullanıcının tüm cihaz kayıtlarını (cihazlar), fırçalarını,
-- fırçalama kayıtlarını, diş randevularını ve auth.users hesabını tek bir
-- güvenli işlemde kalıcı olarak siler.
-- Not: Avatar dosyaları Supabase Storage API kısıtı nedeniyle RPC öncesinde
-- istemci tarafında Storage API (brush_avatars) üzerinden silinir.

drop function if exists public.delete_user_account();
drop function if exists public.delete_user_account(text);

create or replace function public.delete_user_account(p_device_id text default null)
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_uid uuid := auth.uid();
  v_email text;
  v_device_ids text[];
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select lower(btrim(email)) into v_email
  from auth.users
  where id = v_uid;

  -- Kullanıcıya ait tüm cihaz_id'leri topla (user_id, email veya gönderilen p_device_id üzerinden)
  select array_agg(distinct cid)
  into v_device_ids
  from (
    select cihaz_id as cid
    from public.cihazlar
    where user_id = v_uid
       or (v_email is not null and lower(btrim(coalesce(email, ''))) = v_email)
    union
    select btrim(p_device_id) as cid
    where p_device_id is not null and btrim(p_device_id) <> ''
  ) t
  where cid is not null and btrim(cid) <> '';

  v_device_ids := coalesce(v_device_ids, array[]::text[]);

  -- 1. İlişkili tüm public tablolardaki kayıtları cihaz_id üzerinden sil
  if array_length(v_device_ids, 1) > 0 then
    delete from public.fircalama_kayitlari
    where cihaz_id = any(v_device_ids);

    delete from public.dis_randevulari
    where cihaz_id = any(v_device_ids);

    delete from public.dis_fircalari
    where cihaz_id = any(v_device_ids);
  end if;

  delete from public.cihazlar
  where user_id = v_uid
     or (v_email is not null and lower(btrim(coalesce(email, ''))) = v_email)
     or cihaz_id = any(v_device_ids);

  -- 2. Kullanıcının auth.users kaydını kalıcı olarak sil
  delete from auth.users where id = v_uid;
end;
$$;

revoke all on function public.delete_user_account(text) from public;
grant execute on function public.delete_user_account(text) to authenticated;
