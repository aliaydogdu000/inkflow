-- Oturumsuz (anon) çağrılabilen SECURITY DEFINER fonksiyonları kapat.
--
-- Güvenlik denetçisi (dev, 2026-10-09): aşağıdakiler anon'a doğrudan
-- EXECUTE verilmiş hâlde (baseline yalnız PUBLIC'ten revoke ediyordu,
-- Supabase'in varsayılan yetkileri anon'a ayrıca veriyor). Hiçbiri oturumsuz
-- çağrılmak için değil: uygulama hepsini oturum açmış kullanıcıyla çağırıyor,
-- public booking sayfası service_role'lü Edge Function'lardan geçiyor ve
-- anon'a bağlı hiçbir RLS politikası bunlara dayanmıyor. İçlerinde
-- current_studio_id() kontrolü olduğu için anon ile zarar veremiyorlardı;
-- bu, derinlemesine savunma.
--
-- handle_new_user (auth.users tetikleyicisi) ve rls_auto_enable (olay
-- tetikleyicisi) RPC hedefi değil: authenticated'dan da alınır. Postgres
-- tetikleyici fonksiyonunun EXECUTE yetkisini yalnız tetikleyici
-- oluşturulurken denetler; tetikleyiciler çalışmaya devam eder.
--
-- Revoke idempotent: prod'da bazıları zaten kapalıysa bir şey değişmez.

revoke execute on function public.anonymize_customer(uuid, text) from anon;
revoke execute on function public.current_studio_id() from anon;
revoke execute on function public.current_user_role() from anon;
revoke execute on function public.invite_artist(text, text) from anon;
revoke execute on function public.remove_artist(uuid) from anon;
revoke execute on function public.update_artist_role(uuid, text) from anon;

revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
