


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


CREATE EXTENSION IF NOT EXISTS "pg_cron" WITH SCHEMA "pg_catalog";






COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE EXTENSION IF NOT EXISTS "pg_net" WITH SCHEMA "public";






CREATE EXTENSION IF NOT EXISTS "pg_stat_statements" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "pgcrypto" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "supabase_vault" WITH SCHEMA "vault";






CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA "extensions";






CREATE OR REPLACE FUNCTION "public"."anonymize_customer"("target_customer_id" "uuid", "reason" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
declare
  caller_studio_id uuid;
  target_studio_id uuid;
begin
  caller_studio_id := public.current_studio_id();

  select studio_id into target_studio_id from public.customers where id = target_customer_id;

  if target_studio_id is null then
    raise exception 'Customer not found';
  end if;

  if target_studio_id is distinct from caller_studio_id then
    raise exception 'Not authorized to modify this customer';
  end if;

  update public.customers
  set name = 'Erased Customer',
      email = null,
      phone = null,
      is_anonymized = true
  where id = target_customer_id;

  insert into public.deletion_log (studio_id, customer_id, deleted_by, reason)
  values (caller_studio_id, target_customer_id, auth.uid(), reason);
end;
$$;


ALTER FUNCTION "public"."anonymize_customer"("target_customer_id" "uuid", "reason" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."current_studio_id"() RETURNS "uuid"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  select studio_id from public.artists where user_id = auth.uid() limit 1;
$$;


ALTER FUNCTION "public"."current_studio_id"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."current_user_role"() RETURNS "text"
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  select role from public.artists where user_id = auth.uid() limit 1;
$$;


ALTER FUNCTION "public"."current_user_role"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."generate_studio_slug"("base_name" "text") RETURNS "text"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public'
    AS $$
declare
  base_slug text;
  candidate text;
  attempt int := 0;
begin
  base_slug := lower(regexp_replace(base_name, '[^a-zA-Z0-9]+', '-', 'g'));
  base_slug := trim(both '-' from base_slug);
  if base_slug is null or base_slug = '' then
    base_slug := 'studio';
  end if;
  base_slug := left(base_slug, 40);

  candidate := base_slug;
  loop
    exit when not exists (select 1 from public.studios where slug = candidate);
    attempt := attempt + 1;
    candidate := base_slug || '-' || substr(md5(random()::text || attempt::text), 1, 5);
    if attempt > 10 then
      candidate := base_slug || '-' || substr(md5(gen_random_uuid()::text), 1, 8);
      exit;
    end if;
  end loop;

  return candidate;
end;
$$;


ALTER FUNCTION "public"."generate_studio_slug"("base_name" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_vault_secret"("secret_name" "text") RETURNS "text"
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
  select decrypted_secret from vault.decrypted_secrets where name = secret_name;
$$;


ALTER FUNCTION "public"."get_vault_secret"("secret_name" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."handle_new_user"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
declare
  new_studio_id uuid;
  pending_artist_id uuid;
begin
  select id into pending_artist_id
  from public.artists
  where lower(email) = lower(new.email) and user_id is null
  order by created_at asc
  limit 1;

  if pending_artist_id is not null then
    update public.artists
    set user_id = new.id,
        status = 'active',
        name = coalesce(new.raw_user_meta_data->>'full_name', name)
    where id = pending_artist_id;
    return new;
  end if;

  insert into public.studios (name)
  values (coalesce(new.raw_user_meta_data->>'studio_name', split_part(new.email, '@', 1) || '''s Studio'))
  returning id into new_studio_id;

  insert into public.artists (user_id, studio_id, name, role, status)
  values (new.id, new_studio_id, coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)), 'owner', 'active');

  return new;
end;
$$;


ALTER FUNCTION "public"."handle_new_user"() OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."artists" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid",
    "studio_id" "uuid",
    "name" character varying(255) NOT NULL,
    "role" character varying(50) DEFAULT 'artist'::character varying,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "email" "text",
    "status" character varying DEFAULT 'active'::character varying NOT NULL,
    "working_hours" "jsonb" DEFAULT '{}'::"jsonb" NOT NULL,
    CONSTRAINT "artists_status_check" CHECK ((("status")::"text" = ANY ((ARRAY['invited'::character varying, 'active'::character varying])::"text"[])))
);


ALTER TABLE "public"."artists" OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."invite_artist"("target_email" "text", "target_name" "text") RETURNS "public"."artists"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
declare
  caller_studio_id uuid;
  new_row public.artists;
begin
  if public.current_user_role() is distinct from 'owner' then
    raise exception 'Only studio owners can invite staff';
  end if;
  caller_studio_id := public.current_studio_id();
  if caller_studio_id is null then
    raise exception 'Caller has no studio';
  end if;
  if exists (select 1 from public.artists where studio_id = caller_studio_id and lower(email) = lower(target_email)) then
    raise exception 'This email has already been invited or is already staff';
  end if;
  insert into public.artists (studio_id, name, email, role, status)
  values (caller_studio_id, target_name, target_email, 'artist', 'invited')
  returning * into new_row;
  return new_row;
end;
$$;


ALTER FUNCTION "public"."invite_artist"("target_email" "text", "target_name" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."notify_appointment_completed"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
begin
  perform net.http_post(
    url := 'https://qzchujgzsurrlgjwungd.supabase.co/functions/v1/send-aftercare',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')
    ),
    body := jsonb_build_object('appointment_id', new.id)
  );
  return new;
end;
$$;


ALTER FUNCTION "public"."notify_appointment_completed"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."remove_artist"("target_artist_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
declare
  caller_studio_id uuid;
  target_studio_id uuid;
  target_user_id uuid;
begin
  if public.current_user_role() is distinct from 'owner' then
    raise exception 'Only studio owners can remove staff';
  end if;
  caller_studio_id := public.current_studio_id();
  select studio_id, user_id into target_studio_id, target_user_id from public.artists where id = target_artist_id;
  if target_studio_id is null then raise exception 'Artist not found'; end if;
  if target_studio_id is distinct from caller_studio_id then raise exception 'Not authorized to modify this artist'; end if;
  if target_user_id = auth.uid() then raise exception 'Cannot remove yourself'; end if;
  delete from public.artists where id = target_artist_id;
end;
$$;


ALTER FUNCTION "public"."remove_artist"("target_artist_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."rls_auto_enable"() RETURNS "event_trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'pg_catalog'
    AS $$
DECLARE
  cmd record;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        EXECUTE format('alter table if exists %s enable row level security', cmd.object_identity);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$$;


ALTER FUNCTION "public"."rls_auto_enable"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."set_studio_slug"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public'
    AS $$
begin
  if new.slug is null or new.slug = '' then
    new.slug := public.generate_studio_slug(new.name);
  end if;
  return new;
end;
$$;


ALTER FUNCTION "public"."set_studio_slug"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_artist_role"("target_artist_id" "uuid", "new_role" "text") RETURNS "public"."artists"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
declare
  caller_studio_id uuid;
  target_studio_id uuid;
  updated_row public.artists;
begin
  if new_role not in ('owner', 'artist') then raise exception 'Invalid role'; end if;
  if public.current_user_role() is distinct from 'owner' then raise exception 'Only studio owners can change roles'; end if;
  caller_studio_id := public.current_studio_id();
  select studio_id into target_studio_id from public.artists where id = target_artist_id;
  if target_studio_id is null then raise exception 'Artist not found'; end if;
  if target_studio_id is distinct from caller_studio_id then raise exception 'Not authorized to modify this artist'; end if;
  update public.artists set role = new_role where id = target_artist_id returning * into updated_row;
  return updated_row;
end;
$$;


ALTER FUNCTION "public"."update_artist_role"("target_artist_id" "uuid", "new_role" "text") OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."appointment_inks" (
    "appointment_id" "uuid" NOT NULL,
    "inventory_id" "uuid" NOT NULL
);


ALTER TABLE "public"."appointment_inks" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."appointment_requests" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "studio_id" "uuid" DEFAULT "public"."current_studio_id"(),
    "customer_name" character varying(255) NOT NULL,
    "customer_email" character varying(255),
    "customer_phone" character varying(255),
    "tattoo_description" "text" NOT NULL,
    "preferred_date" timestamp with time zone,
    "status" character varying(50) DEFAULT 'pending'::character varying,
    "created_at" timestamp with time zone DEFAULT "now"(),
    "photo_path" "text"
);


ALTER TABLE "public"."appointment_requests" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."appointments" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "studio_id" "uuid" DEFAULT "public"."current_studio_id"(),
    "artist_id" "uuid",
    "customer_id" "uuid",
    "appointment_date" timestamp with time zone NOT NULL,
    "status" character varying(50) DEFAULT 'pending'::character varying,
    "notes" "text",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "reminder_sent_at" timestamp with time zone,
    "aftercare_sent_at" timestamp with time zone,
    "photo_path" "text"
);


ALTER TABLE "public"."appointments" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."booking_request_log" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "studio_id" "uuid" NOT NULL,
    "ip_hash" "text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."booking_request_log" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."consent_forms" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "studio_id" "uuid" DEFAULT "public"."current_studio_id"(),
    "customer_id" "uuid",
    "appointment_id" "uuid",
    "form_data" "jsonb" NOT NULL,
    "signature_path" "text",
    "created_at" timestamp with time zone DEFAULT "now"(),
    "form_type" character varying DEFAULT 'intake'::character varying NOT NULL,
    CONSTRAINT "consent_forms_form_type_check" CHECK ((("form_type")::"text" = ANY ((ARRAY['intake'::character varying, 'guardian'::character varying, 'photo_release'::character varying, 'aftercare'::character varying])::"text"[])))
);


ALTER TABLE "public"."consent_forms" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."customers" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "studio_id" "uuid" DEFAULT "public"."current_studio_id"(),
    "name" character varying(255) NOT NULL,
    "email" character varying(255),
    "phone" character varying(50),
    "created_at" timestamp with time zone DEFAULT "now"(),
    "is_anonymized" boolean DEFAULT false NOT NULL,
    "notes" "text",
    "photo_path" "text",
    "viewed_at" timestamp with time zone
);


ALTER TABLE "public"."customers" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."deletion_log" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "studio_id" "uuid" NOT NULL,
    "customer_id" "uuid" NOT NULL,
    "deleted_by" "uuid",
    "reason" "text",
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."deletion_log" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."device_tokens" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "studio_id" "uuid" DEFAULT "public"."current_studio_id"() NOT NULL,
    "token" "text" NOT NULL,
    "platform" "text" NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "device_tokens_platform_check" CHECK (("platform" = ANY (ARRAY['ios'::"text", 'android'::"text"])))
);


ALTER TABLE "public"."device_tokens" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."inventory" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "studio_id" "uuid" DEFAULT "public"."current_studio_id"(),
    "item_name" character varying(255) NOT NULL,
    "brand" character varying(255),
    "lot_number" character varying(100),
    "hex_color" character varying(10),
    "expiration_date" "date",
    "opened_date" "date",
    "is_active" boolean DEFAULT true,
    "created_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."inventory" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."payments" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "studio_id" "uuid" DEFAULT "public"."current_studio_id"(),
    "appointment_id" "uuid",
    "customer_id" "uuid",
    "amount" numeric(10,2) NOT NULL,
    "payment_type" character varying(50) DEFAULT 'full'::character varying,
    "payment_method" character varying(50),
    "payment_date" timestamp with time zone DEFAULT "now"(),
    "created_at" timestamp with time zone DEFAULT "now"()
);


ALTER TABLE "public"."payments" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."studios" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "name" character varying(255) NOT NULL,
    "address" "text",
    "phone" character varying(50),
    "created_at" timestamp with time zone DEFAULT "now"(),
    "subscription_status" character varying DEFAULT 'trial'::character varying NOT NULL,
    "trial_ends_at" timestamp with time zone DEFAULT ("now"() + '14 days'::interval) NOT NULL,
    "subscription_expires_at" timestamp with time zone,
    "currency" character varying DEFAULT 'TRY'::character varying NOT NULL,
    "slug" "text" NOT NULL,
    CONSTRAINT "studios_currency_check" CHECK ((("currency")::"text" = ANY ((ARRAY['TRY'::character varying, 'USD'::character varying, 'EUR'::character varying])::"text"[]))),
    CONSTRAINT "studios_subscription_status_check" CHECK ((("subscription_status")::"text" = ANY ((ARRAY['trial'::character varying, 'active'::character varying, 'expired'::character varying, 'cancelled'::character varying])::"text"[])))
);


ALTER TABLE "public"."studios" OWNER TO "postgres";


ALTER TABLE ONLY "public"."appointment_inks"
    ADD CONSTRAINT "appointment_inks_pkey" PRIMARY KEY ("appointment_id", "inventory_id");



ALTER TABLE ONLY "public"."appointment_requests"
    ADD CONSTRAINT "appointment_requests_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."appointments"
    ADD CONSTRAINT "appointments_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."artists"
    ADD CONSTRAINT "artists_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."booking_request_log"
    ADD CONSTRAINT "booking_request_log_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."consent_forms"
    ADD CONSTRAINT "consent_forms_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."customers"
    ADD CONSTRAINT "customers_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."deletion_log"
    ADD CONSTRAINT "deletion_log_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."device_tokens"
    ADD CONSTRAINT "device_tokens_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."inventory"
    ADD CONSTRAINT "inventory_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."payments"
    ADD CONSTRAINT "payments_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."studios"
    ADD CONSTRAINT "studios_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."studios"
    ADD CONSTRAINT "studios_slug_unique" UNIQUE ("slug");



CREATE INDEX "artists_email_lower_idx" ON "public"."artists" USING "btree" ("lower"("email"));



CREATE INDEX "booking_request_log_lookup_idx" ON "public"."booking_request_log" USING "btree" ("studio_id", "ip_hash", "created_at");



CREATE UNIQUE INDEX "consent_forms_appointment_type_unique" ON "public"."consent_forms" USING "btree" ("appointment_id", "form_type");



CREATE INDEX "device_tokens_studio_id_idx" ON "public"."device_tokens" USING "btree" ("studio_id");



CREATE UNIQUE INDEX "device_tokens_token_key" ON "public"."device_tokens" USING "btree" ("token");



CREATE INDEX "idx_appointment_inks_inventory_id" ON "public"."appointment_inks" USING "btree" ("inventory_id");



CREATE INDEX "idx_appointment_requests_studio_id" ON "public"."appointment_requests" USING "btree" ("studio_id");



CREATE INDEX "idx_appointments_artist_id" ON "public"."appointments" USING "btree" ("artist_id");



CREATE INDEX "idx_appointments_customer_id" ON "public"."appointments" USING "btree" ("customer_id");



CREATE INDEX "idx_appointments_studio_id" ON "public"."appointments" USING "btree" ("studio_id");



CREATE INDEX "idx_artists_studio_id" ON "public"."artists" USING "btree" ("studio_id");



CREATE INDEX "idx_artists_user_id" ON "public"."artists" USING "btree" ("user_id");



CREATE INDEX "idx_consent_forms_customer_id" ON "public"."consent_forms" USING "btree" ("customer_id");



CREATE INDEX "idx_consent_forms_studio_id" ON "public"."consent_forms" USING "btree" ("studio_id");



CREATE INDEX "idx_customers_studio_id" ON "public"."customers" USING "btree" ("studio_id");



CREATE INDEX "idx_deletion_log_customer_id" ON "public"."deletion_log" USING "btree" ("customer_id");



CREATE INDEX "idx_deletion_log_deleted_by" ON "public"."deletion_log" USING "btree" ("deleted_by");



CREATE INDEX "idx_deletion_log_studio_id" ON "public"."deletion_log" USING "btree" ("studio_id");



CREATE INDEX "idx_device_tokens_user_id" ON "public"."device_tokens" USING "btree" ("user_id");



CREATE INDEX "idx_payments_appointment_id" ON "public"."payments" USING "btree" ("appointment_id");



CREATE INDEX "idx_payments_customer_id" ON "public"."payments" USING "btree" ("customer_id");



CREATE OR REPLACE TRIGGER "trg_appointment_completed_aftercare" AFTER UPDATE OF "status" ON "public"."appointments" FOR EACH ROW WHEN (((("new"."status")::"text" = 'completed'::"text") AND (("old"."status")::"text" IS DISTINCT FROM 'completed'::"text") AND ("new"."aftercare_sent_at" IS NULL))) EXECUTE FUNCTION "public"."notify_appointment_completed"();



CREATE OR REPLACE TRIGGER "trg_set_studio_slug" BEFORE INSERT ON "public"."studios" FOR EACH ROW EXECUTE FUNCTION "public"."set_studio_slug"();



ALTER TABLE ONLY "public"."appointment_inks"
    ADD CONSTRAINT "appointment_inks_appointment_id_fkey" FOREIGN KEY ("appointment_id") REFERENCES "public"."appointments"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."appointment_inks"
    ADD CONSTRAINT "appointment_inks_inventory_id_fkey" FOREIGN KEY ("inventory_id") REFERENCES "public"."inventory"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."appointment_requests"
    ADD CONSTRAINT "appointment_requests_studio_id_fkey" FOREIGN KEY ("studio_id") REFERENCES "public"."studios"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."appointments"
    ADD CONSTRAINT "appointments_artist_id_fkey" FOREIGN KEY ("artist_id") REFERENCES "public"."artists"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."appointments"
    ADD CONSTRAINT "appointments_customer_id_fkey" FOREIGN KEY ("customer_id") REFERENCES "public"."customers"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."appointments"
    ADD CONSTRAINT "appointments_studio_id_fkey" FOREIGN KEY ("studio_id") REFERENCES "public"."studios"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."artists"
    ADD CONSTRAINT "artists_studio_id_fkey" FOREIGN KEY ("studio_id") REFERENCES "public"."studios"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."artists"
    ADD CONSTRAINT "artists_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."booking_request_log"
    ADD CONSTRAINT "booking_request_log_studio_id_fkey" FOREIGN KEY ("studio_id") REFERENCES "public"."studios"("id");



ALTER TABLE ONLY "public"."consent_forms"
    ADD CONSTRAINT "consent_forms_appointment_id_fkey" FOREIGN KEY ("appointment_id") REFERENCES "public"."appointments"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."consent_forms"
    ADD CONSTRAINT "consent_forms_customer_id_fkey" FOREIGN KEY ("customer_id") REFERENCES "public"."customers"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."consent_forms"
    ADD CONSTRAINT "consent_forms_studio_id_fkey" FOREIGN KEY ("studio_id") REFERENCES "public"."studios"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."customers"
    ADD CONSTRAINT "customers_studio_id_fkey" FOREIGN KEY ("studio_id") REFERENCES "public"."studios"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."deletion_log"
    ADD CONSTRAINT "deletion_log_customer_id_fkey" FOREIGN KEY ("customer_id") REFERENCES "public"."customers"("id");



ALTER TABLE ONLY "public"."deletion_log"
    ADD CONSTRAINT "deletion_log_deleted_by_fkey" FOREIGN KEY ("deleted_by") REFERENCES "auth"."users"("id");



ALTER TABLE ONLY "public"."deletion_log"
    ADD CONSTRAINT "deletion_log_studio_id_fkey" FOREIGN KEY ("studio_id") REFERENCES "public"."studios"("id");



ALTER TABLE ONLY "public"."device_tokens"
    ADD CONSTRAINT "device_tokens_studio_id_fkey" FOREIGN KEY ("studio_id") REFERENCES "public"."studios"("id");



ALTER TABLE ONLY "public"."device_tokens"
    ADD CONSTRAINT "device_tokens_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."payments"
    ADD CONSTRAINT "payments_appointment_id_fkey" FOREIGN KEY ("appointment_id") REFERENCES "public"."appointments"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."payments"
    ADD CONSTRAINT "payments_customer_id_fkey" FOREIGN KEY ("customer_id") REFERENCES "public"."customers"("id") ON DELETE SET NULL;



ALTER TABLE "public"."appointment_inks" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "appointment_inks_delete" ON "public"."appointment_inks" FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM "public"."appointments" "a"
  WHERE (("a"."id" = "appointment_inks"."appointment_id") AND ("a"."studio_id" = "public"."current_studio_id"())))));



CREATE POLICY "appointment_inks_insert" ON "public"."appointment_inks" FOR INSERT TO "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM "public"."appointments" "a"
  WHERE (("a"."id" = "appointment_inks"."appointment_id") AND ("a"."studio_id" = "public"."current_studio_id"())))));



CREATE POLICY "appointment_inks_select" ON "public"."appointment_inks" FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM "public"."appointments" "a"
  WHERE (("a"."id" = "appointment_inks"."appointment_id") AND ("a"."studio_id" = "public"."current_studio_id"())))));



ALTER TABLE "public"."appointment_requests" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "appointment_requests_delete" ON "public"."appointment_requests" FOR DELETE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "appointment_requests_insert" ON "public"."appointment_requests" FOR INSERT TO "authenticated" WITH CHECK (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "appointment_requests_select" ON "public"."appointment_requests" FOR SELECT TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "appointment_requests_update" ON "public"."appointment_requests" FOR UPDATE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"())) WITH CHECK (("studio_id" = "public"."current_studio_id"()));



ALTER TABLE "public"."appointments" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "appointments_delete" ON "public"."appointments" FOR DELETE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "appointments_insert" ON "public"."appointments" FOR INSERT TO "authenticated" WITH CHECK (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "appointments_select" ON "public"."appointments" FOR SELECT TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "appointments_update" ON "public"."appointments" FOR UPDATE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"())) WITH CHECK (("studio_id" = "public"."current_studio_id"()));



ALTER TABLE "public"."artists" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "artists_select_same_studio" ON "public"."artists" FOR SELECT TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "artists_update_own" ON "public"."artists" FOR UPDATE TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "artists_update_owner" ON "public"."artists" FOR UPDATE TO "authenticated" USING ((("studio_id" = "public"."current_studio_id"()) AND ("public"."current_user_role"() = 'owner'::"text"))) WITH CHECK ((("studio_id" = "public"."current_studio_id"()) AND ("public"."current_user_role"() = 'owner'::"text")));



ALTER TABLE "public"."booking_request_log" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."consent_forms" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "consent_forms_delete" ON "public"."consent_forms" FOR DELETE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "consent_forms_insert" ON "public"."consent_forms" FOR INSERT TO "authenticated" WITH CHECK (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "consent_forms_select" ON "public"."consent_forms" FOR SELECT TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "consent_forms_update" ON "public"."consent_forms" FOR UPDATE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"())) WITH CHECK (("studio_id" = "public"."current_studio_id"()));



ALTER TABLE "public"."customers" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "customers_delete" ON "public"."customers" FOR DELETE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "customers_insert" ON "public"."customers" FOR INSERT TO "authenticated" WITH CHECK (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "customers_select" ON "public"."customers" FOR SELECT TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "customers_update" ON "public"."customers" FOR UPDATE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"())) WITH CHECK (("studio_id" = "public"."current_studio_id"()));



ALTER TABLE "public"."deletion_log" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "deletion_log_insert_own_studio" ON "public"."deletion_log" FOR INSERT TO "authenticated" WITH CHECK (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "deletion_log_select_own_studio" ON "public"."deletion_log" FOR SELECT TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



ALTER TABLE "public"."device_tokens" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "device_tokens_delete_own" ON "public"."device_tokens" FOR DELETE TO "authenticated" USING (("user_id" = "auth"."uid"()));



CREATE POLICY "device_tokens_insert_own" ON "public"."device_tokens" FOR INSERT TO "authenticated" WITH CHECK (("user_id" = "auth"."uid"()));



CREATE POLICY "device_tokens_select_own" ON "public"."device_tokens" FOR SELECT TO "authenticated" USING (("user_id" = "auth"."uid"()));



CREATE POLICY "device_tokens_update_own" ON "public"."device_tokens" FOR UPDATE TO "authenticated" USING (("user_id" = "auth"."uid"())) WITH CHECK (("user_id" = "auth"."uid"()));



ALTER TABLE "public"."inventory" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "inventory_delete" ON "public"."inventory" FOR DELETE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "inventory_insert" ON "public"."inventory" FOR INSERT TO "authenticated" WITH CHECK (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "inventory_select" ON "public"."inventory" FOR SELECT TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "inventory_update" ON "public"."inventory" FOR UPDATE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"())) WITH CHECK (("studio_id" = "public"."current_studio_id"()));



ALTER TABLE "public"."payments" ENABLE ROW LEVEL SECURITY;


CREATE POLICY "payments_delete" ON "public"."payments" FOR DELETE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "payments_insert" ON "public"."payments" FOR INSERT TO "authenticated" WITH CHECK (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "payments_select" ON "public"."payments" FOR SELECT TO "authenticated" USING (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "payments_update" ON "public"."payments" FOR UPDATE TO "authenticated" USING (("studio_id" = "public"."current_studio_id"())) WITH CHECK (("studio_id" = "public"."current_studio_id"()));



CREATE POLICY "studio_select_own" ON "public"."studios" FOR SELECT TO "authenticated" USING (("id" = "public"."current_studio_id"()));



CREATE POLICY "studio_update_own" ON "public"."studios" FOR UPDATE TO "authenticated" USING (("id" = "public"."current_studio_id"())) WITH CHECK (("id" = "public"."current_studio_id"()));



ALTER TABLE "public"."studios" ENABLE ROW LEVEL SECURITY;




ALTER PUBLICATION "supabase_realtime" OWNER TO "postgres";





GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";














































































































































































REVOKE ALL ON FUNCTION "public"."anonymize_customer"("target_customer_id" "uuid", "reason" "text") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."anonymize_customer"("target_customer_id" "uuid", "reason" "text") TO "authenticated";



REVOKE ALL ON FUNCTION "public"."current_studio_id"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."current_studio_id"() TO "authenticated";



REVOKE ALL ON FUNCTION "public"."current_user_role"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."current_user_role"() TO "authenticated";



REVOKE ALL ON FUNCTION "public"."get_vault_secret"("secret_name" "text") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."get_vault_secret"("secret_name" "text") TO "service_role";



REVOKE ALL ON FUNCTION "public"."handle_new_user"() FROM PUBLIC;



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."artists" TO "anon";
GRANT SELECT,INSERT,REFERENCES,DELETE,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."artists" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."artists" TO "service_role";



GRANT UPDATE("name") ON TABLE "public"."artists" TO "authenticated";



GRANT UPDATE("working_hours") ON TABLE "public"."artists" TO "authenticated";



REVOKE ALL ON FUNCTION "public"."invite_artist"("target_email" "text", "target_name" "text") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."invite_artist"("target_email" "text", "target_name" "text") TO "authenticated";



REVOKE ALL ON FUNCTION "public"."notify_appointment_completed"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "public"."remove_artist"("target_artist_id" "uuid") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."remove_artist"("target_artist_id" "uuid") TO "authenticated";



REVOKE ALL ON FUNCTION "public"."rls_auto_enable"() FROM PUBLIC;



REVOKE ALL ON FUNCTION "public"."update_artist_role"("target_artist_id" "uuid", "new_role" "text") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."update_artist_role"("target_artist_id" "uuid", "new_role" "text") TO "authenticated";
























GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."appointment_inks" TO "anon";
GRANT ALL ON TABLE "public"."appointment_inks" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."appointment_inks" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."appointment_requests" TO "anon";
GRANT ALL ON TABLE "public"."appointment_requests" TO "authenticated";
GRANT INSERT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."appointment_requests" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."appointments" TO "anon";
GRANT ALL ON TABLE "public"."appointments" TO "authenticated";
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN,UPDATE ON TABLE "public"."appointments" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."booking_request_log" TO "anon";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."booking_request_log" TO "authenticated";
GRANT SELECT,INSERT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."booking_request_log" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."consent_forms" TO "anon";
GRANT ALL ON TABLE "public"."consent_forms" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."consent_forms" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."customers" TO "anon";
GRANT ALL ON TABLE "public"."customers" TO "authenticated";
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."customers" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."deletion_log" TO "anon";
GRANT SELECT,INSERT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."deletion_log" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."deletion_log" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."device_tokens" TO "anon";
GRANT ALL ON TABLE "public"."device_tokens" TO "authenticated";
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."device_tokens" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."inventory" TO "anon";
GRANT ALL ON TABLE "public"."inventory" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."inventory" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."payments" TO "anon";
GRANT ALL ON TABLE "public"."payments" TO "authenticated";
GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."payments" TO "service_role";



GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."studios" TO "anon";
GRANT SELECT,INSERT,REFERENCES,DELETE,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."studios" TO "authenticated";
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."studios" TO "service_role";



GRANT UPDATE("name") ON TABLE "public"."studios" TO "authenticated";



GRANT UPDATE("address") ON TABLE "public"."studios" TO "authenticated";



GRANT UPDATE("phone") ON TABLE "public"."studios" TO "authenticated";



GRANT UPDATE("currency") ON TABLE "public"."studios" TO "authenticated";









ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLES TO "service_role";



































