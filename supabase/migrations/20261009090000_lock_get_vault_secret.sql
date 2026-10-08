-- get_vault_secret yalnız service_role'e açık olmalı (Edge Function'lar
-- Vault'u bununla okuyor). 20260703114220 bunu prod'da anon ve
-- authenticated'dan revoke etmişti, ama dev baseline'dan kuruldu ve
-- baseline yalnız PUBLIC'ten revoke ediyordu; Supabase'in varsayılan
-- yetkileri yeni fonksiyonlara anon/authenticated EXECUTE verdiği için dev'de
-- anahtarla herkes /rest/v1/rpc/get_vault_secret çağırabiliyordu.
--
-- Idempotent: prod'da değişiklik yapmaz, dev'de açığı kapatır, yeni bir
-- ortam baseline'dan kurulursa da kapalı başlar.
revoke all on function public.get_vault_secret(text) from public, anon, authenticated;
grant execute on function public.get_vault_secret(text) to service_role;
