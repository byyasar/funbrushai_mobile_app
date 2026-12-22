-- Kullanılmayan (0 satır) tabloları ve ilişkili ölü trigger fonksiyonlarını kaldır
-- Not: public.security_audit_logs (Edge Functions), public.cihazlar, public.dis_fircalari,
--      public.fircalama_kayitlari ve public.dis_randevulari aktif olarak kullanıldığı için korunur.

drop table if exists public.dis_hekimleri restrict;
drop table if exists public.dis_macunu restrict;
drop table if exists public.users restrict;

drop function if exists public.update_updated_at_column() restrict;
drop function if exists public.update_statistics_on_brushing_insert() restrict;
