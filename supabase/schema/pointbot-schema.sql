-- PointBot Admin: estrutura do banco (Supabase, projeto pointbot-admin)
-- Exportada em 29/12/2026, só leitura, direto do banco no ar. Cada parte conferida por md5 com o banco.
-- Contém: tipos, tabelas, chaves, índices, view, 57 funções, gatilhos, RLS, políticas, permissões, bucket.
-- NÃO contém: dados (eventos, preços, publicações), usuários do Auth, arquivos das artes, segredos.
-- Para recriar: rode este arquivo inteiro no SQL Editor de um projeto Supabase NOVO e vazio (ver README.md ao lado).
-- Não rode no projeto atual: tudo isso já existe lá.

SET search_path = public;

-- TIPOS

CREATE TYPE public.app_role AS ENUM ('ADMIN_MASTER', 'ADMIN');
CREATE TYPE public.event_status AS ENUM ('ATIVO', 'EM_BREVE', 'INATIVO');
CREATE TYPE public.event_type AS ENUM ('PRE_CAJU_CAMAROTE', 'PRE_CAJU_BLOCOS', 'EVENTO_EXTERNO');
CREATE TYPE public.participation_type AS ENUM ('ARTIST', 'SPECIAL_GUEST');
CREATE TYPE public.payment_scope AS ENUM ('EVENT', 'AREA', 'DATE', 'PACKAGE');
CREATE TYPE public.sale_status AS ENUM ('ON_SALE', 'SOLD_OUT', 'HIDDEN');
CREATE TYPE public.ticket_category AS ENUM ('MEIA', 'SOLIDARIA', 'INTEIRA', 'CASADINHA', 'CUSTOM');

-- TABELAS

CREATE TABLE public.artists (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  name text NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.audit_log (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  user_id uuid,
  action text NOT NULL,
  entity text,
  entity_id text,
  details jsonb DEFAULT '{}'::jsonb NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.blocks (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  event_id uuid NOT NULL,
  event_date_id uuid NOT NULL,
  name text NOT NULL,
  artist_id uuid,
  current_lot integer,
  price numeric(10,2),
  status sale_status DEFAULT 'ON_SALE'::sale_status NOT NULL,
  purchase_url text,
  sort_order integer DEFAULT 0 NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.bot_publication (
  singleton boolean DEFAULT true NOT NULL,
  publication_id uuid,
  status text DEFAULT 'NONE'::text NOT NULL,
  published_at timestamp with time zone,
  published_by uuid,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.bot_settings (
  key text NOT NULL,
  value jsonb DEFAULT '{}'::jsonb NOT NULL,
  description text,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_by uuid
);

CREATE TABLE public.bot_status (
  singleton boolean DEFAULT true NOT NULL,
  whatsapp_status text DEFAULT 'unknown'::text NOT NULL,
  connected boolean DEFAULT false NOT NULL,
  phone_masked text,
  published_version integer,
  degraded boolean DEFAULT false NOT NULL,
  uptime_seconds integer,
  last_connection timestamp with time zone,
  last_disconnect timestamp with time zone,
  last_seen timestamp with time zone,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  qr_code text,
  qr_at timestamp with time zone
);

CREATE TABLE public.event_areas (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  event_id uuid NOT NULL,
  name text NOT NULL,
  current_lot integer,
  status sale_status DEFAULT 'ON_SALE'::sale_status NOT NULL,
  sort_order integer DEFAULT 0 NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.event_artists (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  event_id uuid NOT NULL,
  event_date_id uuid,
  artist_id uuid NOT NULL,
  participation_type participation_type DEFAULT 'ARTIST'::participation_type NOT NULL,
  sort_order integer DEFAULT 0 NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.event_dates (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  event_id uuid NOT NULL,
  event_date date NOT NULL,
  start_time time without time zone,
  status sale_status DEFAULT 'ON_SALE'::sale_status NOT NULL,
  sort_order integer DEFAULT 0 NOT NULL,
  current_lot integer,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.event_versions (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  seq bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  event_id uuid NOT NULL,
  version_number integer NOT NULL,
  snapshot jsonb NOT NULL,
  content_hash text NOT NULL,
  change_summary text NOT NULL,
  event_name text NOT NULL,
  event_type event_type NOT NULL,
  artwork_path text,
  print_path text,
  facets jsonb DEFAULT '{}'::jsonb NOT NULL,
  restored_from_version_id uuid,
  created_by uuid,
  created_by_name text,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.events (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  base_name text NOT NULL,
  display_name text,
  type event_type NOT NULL,
  status event_status DEFAULT 'EM_BREVE'::event_status NOT NULL,
  location text,
  purchase_url text,
  description text,
  artwork_path text,
  send_artwork_whatsapp boolean DEFAULT false NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  created_by uuid,
  updated_by uuid
);

CREATE TABLE public.package_blocks (
  package_id uuid NOT NULL,
  block_id uuid NOT NULL
);

CREATE TABLE public.package_dates (
  package_id uuid NOT NULL,
  event_date_id uuid NOT NULL
);

CREATE TABLE public.package_prices (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  package_id uuid NOT NULL,
  name text NOT NULL,
  category ticket_category DEFAULT 'CUSTOM'::ticket_category NOT NULL,
  amount numeric(10,2) NOT NULL,
  active boolean DEFAULT true NOT NULL,
  sort_order integer DEFAULT 0 NOT NULL
);

CREATE TABLE public.packages (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  event_id uuid NOT NULL,
  name text NOT NULL,
  status sale_status DEFAULT 'ON_SALE'::sale_status NOT NULL,
  price numeric(10,2),
  sort_order integer DEFAULT 0 NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.payment_conditions (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  event_id uuid NOT NULL,
  scope_type payment_scope DEFAULT 'EVENT'::payment_scope NOT NULL,
  scope_id uuid,
  name text NOT NULL,
  payment_method text DEFAULT 'CARTAO'::text NOT NULL,
  card_group text,
  max_installments integer,
  cash_only boolean DEFAULT false NOT NULL,
  has_surcharge boolean DEFAULT false NOT NULL,
  surcharge_text text,
  active boolean DEFAULT true NOT NULL,
  sort_order integer DEFAULT 0 NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.profiles (
  user_id uuid NOT NULL,
  name text NOT NULL,
  email text NOT NULL,
  role app_role DEFAULT 'ADMIN'::app_role NOT NULL,
  active boolean DEFAULT true NOT NULL,
  can_publish boolean DEFAULT false NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  created_by uuid
);

CREATE TABLE public.publications (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  number integer GENERATED ALWAYS AS IDENTITY NOT NULL,
  content jsonb NOT NULL,
  content_hash text NOT NULL,
  versions jsonb DEFAULT '{}'::jsonb NOT NULL,
  summary text,
  published_by uuid,
  published_by_name text,
  published_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.ticket_prices (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  ticket_type_id uuid NOT NULL,
  amount numeric(10,2) NOT NULL,
  active boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.ticket_types (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  event_id uuid NOT NULL,
  area_id uuid,
  event_date_id uuid,
  name text NOT NULL,
  category ticket_category DEFAULT 'CUSTOM'::ticket_category NOT NULL,
  quantity_per_purchase integer DEFAULT 1 NOT NULL,
  active boolean DEFAULT true NOT NULL,
  sort_order integer DEFAULT 0 NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

-- CHAVES E RESTRICOES

ALTER TABLE public.artists ADD CONSTRAINT artists_pkey PRIMARY KEY (id);
ALTER TABLE public.audit_log ADD CONSTRAINT audit_log_pkey PRIMARY KEY (id);
ALTER TABLE public.blocks ADD CONSTRAINT blocks_pkey PRIMARY KEY (id);
ALTER TABLE public.bot_publication ADD CONSTRAINT bot_publication_pkey PRIMARY KEY (singleton);
ALTER TABLE public.bot_settings ADD CONSTRAINT bot_settings_pkey PRIMARY KEY (key);
ALTER TABLE public.bot_status ADD CONSTRAINT bot_status_pkey PRIMARY KEY (singleton);
ALTER TABLE public.event_areas ADD CONSTRAINT event_areas_pkey PRIMARY KEY (id);
ALTER TABLE public.event_artists ADD CONSTRAINT event_artists_pkey PRIMARY KEY (id);
ALTER TABLE public.event_dates ADD CONSTRAINT event_dates_pkey PRIMARY KEY (id);
ALTER TABLE public.event_versions ADD CONSTRAINT event_versions_pkey PRIMARY KEY (id);
ALTER TABLE public.events ADD CONSTRAINT events_pkey PRIMARY KEY (id);
ALTER TABLE public.package_blocks ADD CONSTRAINT package_blocks_pkey PRIMARY KEY (package_id, block_id);
ALTER TABLE public.package_dates ADD CONSTRAINT package_dates_pkey PRIMARY KEY (package_id, event_date_id);
ALTER TABLE public.package_prices ADD CONSTRAINT package_prices_pkey PRIMARY KEY (id);
ALTER TABLE public.packages ADD CONSTRAINT packages_pkey PRIMARY KEY (id);
ALTER TABLE public.payment_conditions ADD CONSTRAINT payment_conditions_pkey PRIMARY KEY (id);
ALTER TABLE public.profiles ADD CONSTRAINT profiles_pkey PRIMARY KEY (user_id);
ALTER TABLE public.publications ADD CONSTRAINT publications_pkey PRIMARY KEY (id);
ALTER TABLE public.ticket_prices ADD CONSTRAINT ticket_prices_pkey PRIMARY KEY (id);
ALTER TABLE public.ticket_types ADD CONSTRAINT ticket_types_pkey PRIMARY KEY (id);
ALTER TABLE public.event_areas ADD CONSTRAINT event_areas_event_id_name_key UNIQUE (event_id, name);
ALTER TABLE public.event_dates ADD CONSTRAINT event_dates_event_id_event_date_key UNIQUE (event_id, event_date);
ALTER TABLE public.event_versions ADD CONSTRAINT event_versions_event_id_version_number_key UNIQUE (event_id, version_number);
ALTER TABLE public.event_versions ADD CONSTRAINT event_versions_seq_key UNIQUE (seq);
ALTER TABLE public.package_prices ADD CONSTRAINT package_prices_package_id_name_key UNIQUE (package_id, name);
ALTER TABLE public.publications ADD CONSTRAINT publications_number_key UNIQUE (number);
ALTER TABLE public.artists ADD CONSTRAINT artists_name_check CHECK ((length(btrim(name)) > 0));
ALTER TABLE public.blocks ADD CONSTRAINT blocks_current_lot_check CHECK (((current_lot IS NULL) OR (current_lot >= 1)));
ALTER TABLE public.blocks ADD CONSTRAINT blocks_name_check CHECK ((length(btrim(name)) > 0));
ALTER TABLE public.blocks ADD CONSTRAINT blocks_price_check CHECK (((price IS NULL) OR (price >= (0)::numeric)));
ALTER TABLE public.bot_publication ADD CONSTRAINT bot_publication_singleton_check CHECK (singleton);
ALTER TABLE public.bot_publication ADD CONSTRAINT bot_publication_status_check CHECK ((status = ANY (ARRAY['NONE'::text, 'PUBLISHED'::text])));
ALTER TABLE public.bot_settings ADD CONSTRAINT bot_settings_key_check CHECK ((key ~ '^[a-z0-9_.]+$'::text));
ALTER TABLE public.bot_status ADD CONSTRAINT bot_status_singleton_check CHECK (singleton);
ALTER TABLE public.event_areas ADD CONSTRAINT event_areas_current_lot_check CHECK (((current_lot IS NULL) OR (current_lot >= 1)));
ALTER TABLE public.event_areas ADD CONSTRAINT event_areas_name_check CHECK ((length(btrim(name)) > 0));
ALTER TABLE public.event_dates ADD CONSTRAINT event_dates_current_lot_check CHECK (((current_lot IS NULL) OR (current_lot >= 1)));
ALTER TABLE public.event_versions ADD CONSTRAINT event_versions_version_number_check CHECK ((version_number >= 1));
ALTER TABLE public.events ADD CONSTRAINT events_artwork_path_check CHECK (((artwork_path IS NULL) OR ((artwork_path !~ '^data:'::text) AND (length(artwork_path) < 500))));
ALTER TABLE public.events ADD CONSTRAINT events_base_name_check CHECK ((length(btrim(base_name)) > 0));
ALTER TABLE public.package_prices ADD CONSTRAINT package_prices_amount_check CHECK ((amount >= (0)::numeric));
ALTER TABLE public.package_prices ADD CONSTRAINT package_prices_name_check CHECK ((length(btrim(name)) > 0));
ALTER TABLE public.packages ADD CONSTRAINT packages_name_check CHECK ((length(btrim(name)) > 0));
ALTER TABLE public.packages ADD CONSTRAINT packages_price_check CHECK (((price IS NULL) OR (price >= (0)::numeric)));
ALTER TABLE public.payment_conditions ADD CONSTRAINT payment_conditions_check CHECK ((cash_only OR ((max_installments >= 1) AND (max_installments <= 24))));
ALTER TABLE public.payment_conditions ADD CONSTRAINT payment_conditions_check1 CHECK (((NOT cash_only) OR ((max_installments IS NULL) AND (NOT has_surcharge))));
ALTER TABLE public.payment_conditions ADD CONSTRAINT payment_conditions_check2 CHECK (((NOT has_surcharge) OR (length(btrim(COALESCE(surcharge_text, ''::text))) > 0)));
ALTER TABLE public.payment_conditions ADD CONSTRAINT payment_conditions_check3 CHECK ((has_surcharge OR (surcharge_text IS NULL)));
ALTER TABLE public.payment_conditions ADD CONSTRAINT payment_conditions_check4 CHECK (((scope_type = 'EVENT'::payment_scope) = (scope_id IS NULL)));
ALTER TABLE public.payment_conditions ADD CONSTRAINT payment_conditions_name_check CHECK ((length(btrim(name)) > 0));
ALTER TABLE public.payment_conditions ADD CONSTRAINT payment_conditions_payment_method_check CHECK ((payment_method = ANY (ARRAY['CARTAO'::text, 'PIX'::text, 'DINHEIRO'::text, 'OUTRO'::text])));
ALTER TABLE public.profiles ADD CONSTRAINT profiles_name_check CHECK ((length(btrim(name)) > 0));
ALTER TABLE public.ticket_prices ADD CONSTRAINT ticket_prices_amount_check CHECK ((amount >= (0)::numeric));
ALTER TABLE public.ticket_types ADD CONSTRAINT ticket_types_check CHECK (((category <> 'CASADINHA'::ticket_category) OR (quantity_per_purchase = 2)));
ALTER TABLE public.ticket_types ADD CONSTRAINT ticket_types_name_check CHECK ((length(btrim(name)) > 0));
ALTER TABLE public.ticket_types ADD CONSTRAINT ticket_types_quantity_per_purchase_check CHECK ((quantity_per_purchase >= 1));
ALTER TABLE public.audit_log ADD CONSTRAINT audit_log_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public.blocks ADD CONSTRAINT blocks_artist_id_fkey FOREIGN KEY (artist_id) REFERENCES artists(id) ON DELETE RESTRICT;
ALTER TABLE public.blocks ADD CONSTRAINT blocks_event_date_id_fkey FOREIGN KEY (event_date_id) REFERENCES event_dates(id) ON DELETE RESTRICT;
ALTER TABLE public.blocks ADD CONSTRAINT blocks_event_id_fkey FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE RESTRICT;
ALTER TABLE public.bot_publication ADD CONSTRAINT bot_publication_publication_id_fkey FOREIGN KEY (publication_id) REFERENCES publications(id) ON DELETE RESTRICT;
ALTER TABLE public.bot_publication ADD CONSTRAINT bot_publication_published_by_fkey FOREIGN KEY (published_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public.bot_settings ADD CONSTRAINT bot_settings_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public.event_areas ADD CONSTRAINT event_areas_event_id_fkey FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE RESTRICT;
ALTER TABLE public.event_artists ADD CONSTRAINT event_artists_artist_id_fkey FOREIGN KEY (artist_id) REFERENCES artists(id) ON DELETE RESTRICT;
ALTER TABLE public.event_artists ADD CONSTRAINT event_artists_event_date_id_fkey FOREIGN KEY (event_date_id) REFERENCES event_dates(id) ON DELETE RESTRICT;
ALTER TABLE public.event_artists ADD CONSTRAINT event_artists_event_id_fkey FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE RESTRICT;
ALTER TABLE public.event_dates ADD CONSTRAINT event_dates_event_id_fkey FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE RESTRICT;
ALTER TABLE public.event_versions ADD CONSTRAINT event_versions_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public.event_versions ADD CONSTRAINT event_versions_event_id_fkey FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE RESTRICT;
ALTER TABLE public.event_versions ADD CONSTRAINT event_versions_restored_from_version_id_fkey FOREIGN KEY (restored_from_version_id) REFERENCES event_versions(id) ON DELETE RESTRICT;
ALTER TABLE public.events ADD CONSTRAINT events_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public.events ADD CONSTRAINT events_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public.package_blocks ADD CONSTRAINT package_blocks_block_id_fkey FOREIGN KEY (block_id) REFERENCES blocks(id) ON DELETE RESTRICT;
ALTER TABLE public.package_blocks ADD CONSTRAINT package_blocks_package_id_fkey FOREIGN KEY (package_id) REFERENCES packages(id) ON DELETE CASCADE;
ALTER TABLE public.package_dates ADD CONSTRAINT package_dates_event_date_id_fkey FOREIGN KEY (event_date_id) REFERENCES event_dates(id) ON DELETE RESTRICT;
ALTER TABLE public.package_dates ADD CONSTRAINT package_dates_package_id_fkey FOREIGN KEY (package_id) REFERENCES packages(id) ON DELETE CASCADE;
ALTER TABLE public.package_prices ADD CONSTRAINT package_prices_package_id_fkey FOREIGN KEY (package_id) REFERENCES packages(id) ON DELETE CASCADE;
ALTER TABLE public.packages ADD CONSTRAINT packages_event_id_fkey FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE RESTRICT;
ALTER TABLE public.payment_conditions ADD CONSTRAINT payment_conditions_event_id_fkey FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE RESTRICT;
ALTER TABLE public.profiles ADD CONSTRAINT profiles_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public.profiles ADD CONSTRAINT profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.publications ADD CONSTRAINT publications_published_by_fkey FOREIGN KEY (published_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public.ticket_prices ADD CONSTRAINT ticket_prices_ticket_type_id_fkey FOREIGN KEY (ticket_type_id) REFERENCES ticket_types(id) ON DELETE CASCADE;
ALTER TABLE public.ticket_types ADD CONSTRAINT ticket_types_area_id_fkey FOREIGN KEY (area_id) REFERENCES event_areas(id) ON DELETE RESTRICT;
ALTER TABLE public.ticket_types ADD CONSTRAINT ticket_types_event_date_id_fkey FOREIGN KEY (event_date_id) REFERENCES event_dates(id) ON DELETE RESTRICT;
ALTER TABLE public.ticket_types ADD CONSTRAINT ticket_types_event_id_fkey FOREIGN KEY (event_id) REFERENCES events(id) ON DELETE RESTRICT;

-- INDICES

CREATE UNIQUE INDEX artists_name_unique ON public.artists USING btree (lower(btrim(name)));
CREATE INDEX blocks_event_date_id_idx ON public.blocks USING btree (event_date_id);
CREATE INDEX blocks_event_id_idx ON public.blocks USING btree (event_id);
CREATE UNIQUE INDEX event_areas_event_name_ci ON public.event_areas USING btree (event_id, lower(btrim(name)));
CREATE UNIQUE INDEX event_artists_unique ON public.event_artists USING btree (event_id, COALESCE(event_date_id, '00000000-0000-0000-0000-000000000000'::uuid), artist_id, participation_type);
CREATE INDEX event_artists_artist_id_idx ON public.event_artists USING btree (artist_id);
CREATE INDEX event_dates_event_date_idx ON public.event_dates USING btree (event_date);
CREATE INDEX event_versions_event_idx ON public.event_versions USING btree (event_id, version_number DESC);
CREATE INDEX event_versions_created_idx ON public.event_versions USING btree (created_at DESC);
CREATE INDEX packages_event_id_idx ON public.packages USING btree (event_id);
CREATE UNIQUE INDEX packages_event_name_unique ON public.packages USING btree (event_id, lower(btrim(name)));
CREATE INDEX payment_conditions_event_id_idx ON public.payment_conditions USING btree (event_id);
CREATE UNIQUE INDEX profiles_one_master ON public.profiles USING btree (role) WHERE (role = 'ADMIN_MASTER'::app_role);
CREATE UNIQUE INDEX profiles_email_unique ON public.profiles USING btree (lower(email));
CREATE UNIQUE INDEX ticket_prices_one_active ON public.ticket_prices USING btree (ticket_type_id) WHERE active;
CREATE INDEX ticket_types_event_date_id_idx ON public.ticket_types USING btree (event_date_id);
CREATE UNIQUE INDEX ticket_types_day_name_unique ON public.ticket_types USING btree (event_date_id, lower(btrim(name))) WHERE ((event_date_id IS NOT NULL) AND (area_id IS NULL));
CREATE INDEX ticket_types_area_id_idx ON public.ticket_types USING btree (area_id);
CREATE UNIQUE INDEX ticket_types_area_one_casadinha ON public.ticket_types USING btree (area_id) WHERE ((area_id IS NOT NULL) AND (category = 'CASADINHA'::ticket_category));
CREATE INDEX ticket_types_event_id_idx ON public.ticket_types USING btree (event_id);
CREATE UNIQUE INDEX ticket_types_area_name_unique ON public.ticket_types USING btree (area_id, lower(btrim(name))) WHERE (area_id IS NOT NULL);

-- VIEWS

CREATE VIEW public.events_display WITH (security_invoker=true) AS
 SELECT e.id,
    e.base_name,
    e.display_name,
    e.type,
    e.status,
    e.location,
    e.purchase_url,
    e.description,
    e.artwork_path,
    e.send_artwork_whatsapp,
    e.created_at,
    e.updated_at,
    e.created_by,
    e.updated_by,
    COALESCE(e.display_name,
        CASE
            WHEN ((e.type = ANY (ARRAY['PRE_CAJU_CAMAROTE'::event_type, 'PRE_CAJU_BLOCOS'::event_type])) AND (y.first_date IS NOT NULL)) THEN ((e.base_name || ' '::text) || (EXTRACT(year FROM y.first_date))::integer)
            ELSE e.base_name
        END) AS shown_name,
    y.first_date
   FROM (events e
     LEFT JOIN LATERAL ( SELECT min(d.event_date) AS first_date
           FROM event_dates d
          WHERE (d.event_id = e.id)) y ON (true));

-- FUNCOES

CREATE OR REPLACE FUNCTION public._bot_names(p_snap jsonb, p_today date, p_kind text, p_day text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  select coalesce(jsonb_agg(n order by o), '[]'::jsonb) from (
    select a->>'name' n, min((a->>'sort_order')::int) o
    from jsonb_array_elements(p_snap->'artists') a
    where a->>'participation_type' = p_kind and (
      (p_day is not null and a->>'event_date_id' = p_day) or
      (p_day is null and (a->>'event_date_id' is null or a->>'event_date_id' in
        (select d->>'id' from jsonb_array_elements(p_snap->'dates') d where (d->>'event_date')::date >= p_today))))
    group by a->>'name') q
$function$
;
CREATE OR REPLACE FUNCTION public._bot_pay(p_snap jsonb, p_scope text, p_scope_id text)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('name', c->>'name',
      'label', public.payment_condition_label((c->>'cash_only')::boolean, (c->>'max_installments')::int, (c->>'has_surcharge')::boolean),
      'surcharge_text', case when (c->>'has_surcharge')::boolean then nullif(c->>'surcharge_text', '') end))
      order by (c->>'sort_order')::int, c->>'name'), '[]'::jsonb)
  from jsonb_array_elements(p_snap->'payments') c
  where (c->>'active')::boolean and c->>'scope_type' = p_scope and (p_scope = 'EVENT' or c->>'scope_id' = p_scope_id)
$function$
;
CREATE OR REPLACE FUNCTION public._bot_ts(p text)
 RETURNS timestamp with time zone
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO 'public'
AS $function$
begin
  if p is null or length(p) > 40 then return null; end if;
  return p::timestamptz;
exception when others then return null;
end $function$
;
CREATE OR REPLACE FUNCTION public._bot_types(p_snap jsonb, p_day text, p_area text, p_casadinha boolean)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('name', t->>'name', 'category', t->>'category',
      'quantity', case when (t->>'quantity_per_purchase')::int > 1 then (t->>'quantity_per_purchase')::int end,
      'price', (t->>'price')::numeric)) order by (t->>'sort_order')::int, t->>'name'), '[]'::jsonb)
  from jsonb_array_elements(p_snap->'ticket_types') t
  where (t->>'active')::boolean and t->>'price' is not null
    and ((p_day is not null and t->>'event_date_id' = p_day) or (p_area is not null and t->>'area_id' = p_area))
    and ((t->>'category' = 'CASADINHA') = p_casadinha)
$function$
;
CREATE OR REPLACE FUNCTION public._create_event_version(p_event uuid, p_snap jsonb, p_hash text, p_summary text, p_restored uuid)
 RETURNS event_versions
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_n int; v_row public.event_versions; v_uname text; v_facets jsonb;
begin
  select coalesce(max(version_number), 0) + 1 into v_n from public.event_versions where event_id = p_event;
  select name into v_uname from public.profiles where user_id = auth.uid();
  v_facets := jsonb_build_object(
    'areas', coalesce((select jsonb_agg(a->>'name') from jsonb_array_elements(p_snap->'areas') a), '[]'::jsonb),
    'blocks', coalesce((select jsonb_agg(b->>'name') from jsonb_array_elements(p_snap->'blocks') b), '[]'::jsonb),
    'lots', coalesce((select jsonb_agg(distinct l order by l) from (
        select (x->>'current_lot')::int l from jsonb_array_elements(p_snap->'dates') x
        union all select (x->>'current_lot')::int from jsonb_array_elements(p_snap->'areas') x
        union all select (x->>'current_lot')::int from jsonb_array_elements(p_snap->'blocks') x) q where l is not null), '[]'::jsonb));
  insert into public.event_versions (event_id, version_number, snapshot, content_hash, change_summary, event_name, event_type,
                                     artwork_path, facets, restored_from_version_id, created_by, created_by_name)
  values (p_event, v_n, p_snap, p_hash, p_summary, p_snap#>>'{event,shown_name}', (p_snap#>>'{event,type}')::public.event_type,
          p_snap#>>'{event,artwork_path}', v_facets, p_restored, auth.uid(), v_uname)
  returning * into v_row;
  return v_row;
end $function$
;
CREATE OR REPLACE FUNCTION public._snap_lots(p_arr jsonb)
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
AS $function$ select coalesce(jsonb_agg(jsonb_build_array(e->>'id', e->'current_lot') order by e->>'id'), '[]'::jsonb) from jsonb_array_elements(coalesce(p_arr, '[]'::jsonb)) e $function$
;
CREATE OR REPLACE FUNCTION public._snap_strip(p_arr jsonb, p_keys text[])
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
AS $function$ select coalesce(jsonb_agg(e - p_keys order by e->>'id'), '[]'::jsonb) from jsonb_array_elements(coalesce(p_arr, '[]'::jsonb)) e $function$
;
CREATE OR REPLACE FUNCTION public.app_today()
 RETURNS date
 LANGUAGE sql
 STABLE
AS $function$ select (now() at time zone 'America/Maceio')::date $function$
;
CREATE OR REPLACE FUNCTION public.audit_log_immutable()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$ begin raise exception 'O log de auditoria não pode ser alterado.'; end $function$
;
CREATE OR REPLACE FUNCTION public.bot_api_meta(p_today date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v record;
begin
  select p.number, p.published_at into v from public.bot_publication bp join public.publications p on p.id = bp.publication_id where bp.status = 'PUBLISHED';
  if not found then return jsonb_build_object('published', false); end if;
  return jsonb_build_object('published', true, 'number', v.number, 'published_at', v.published_at);
end $function$
;
CREATE OR REPLACE FUNCTION public.bot_api_payload(p_today date, p_base text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v record;
begin
  select p.number, p.published_at, p.content into v from public.bot_publication bp join public.publications p on p.id = bp.publication_id where bp.status = 'PUBLISHED';
  if not found then return null; end if;
  return public.bot_build_payload(v.content, v.number, v.published_at, p_today, p_base);
end $function$
;
CREATE OR REPLACE FUNCTION public.bot_build_payload(p_content jsonb, p_number integer, p_published_at timestamp with time zone, p_today date, p_base text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
declare v_events jsonb;
begin
  select coalesce(jsonb_agg(q.v order by q.v->>'next_date', q.v->>'name'), '[]'::jsonb) into v_events
    from (select public.bot_event_view(x->'snapshot', p_today, p_base) v from jsonb_array_elements(p_content->'events') x) q
   where q.v is not null and q.v->>'state' in ('ATIVO', 'EM_BREVE');
  return jsonb_build_object('api_version', 1, 'published_version', p_number, 'published_at', p_published_at, 'server_date', p_today,
    'events', v_events, 'messages', p_content#>'{settings,messages}',
    'settings', jsonb_build_object('support', p_content#>'{settings,support}', 'attendance', p_content#>'{settings,attendance}'));
end $function$
;
CREATE OR REPLACE FUNCTION public.bot_event_view(p_snap jsonb, p_today date, p_base text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
declare
  e jsonb := p_snap->'event'; v_type text := p_snap#>>'{event,type}'; v_status text := p_snap#>>'{event,status}';
  v_dates jsonb; v_out jsonb; v_list jsonb; v_item jsonb; d jsonb; a jsonb; b jsonb; pk jsonb; x jsonb; v_ok boolean; v_tmp jsonb; v_arr jsonb;
begin
  select coalesce(jsonb_agg(d2->>'event_date' order by d2->>'event_date'), '[]'::jsonb) into v_dates
    from jsonb_array_elements(p_snap->'dates') d2 where (d2->>'event_date')::date >= p_today;
  if jsonb_array_length(v_dates) = 0 then return null; end if;           -- sem data válida: fora do bot
  v_out := jsonb_build_object('key', e->>'id', 'name', e->>'shown_name', 'type', v_type, 'state', v_status,
                              'next_date', v_dates->>0, 'dates', v_dates);
  if nullif(e->>'location', '') is not null then v_out := v_out || jsonb_build_object('location', e->>'location'); end if;
  if nullif(e->>'purchase_url', '') is not null then v_out := v_out || jsonb_build_object('purchase_url', e->>'purchase_url'); end if;
  if p_base is not null and (e->>'send_artwork_whatsapp')::boolean and nullif(e->>'artwork_path', '') is not null then
    v_out := v_out || jsonb_build_object('artwork_url', p_base || '/' || (e->>'artwork_path')); end if;

  if v_status = 'EM_BREVE' then                                          -- Em breve: sem preços
    v_list := public._bot_names(p_snap, p_today, 'ARTIST', null);
    if jsonb_array_length(v_list) > 0 then v_out := v_out || jsonb_build_object('artists', v_list); end if;
    v_list := public._bot_names(p_snap, p_today, 'SPECIAL_GUEST', null);
    if jsonb_array_length(v_list) > 0 then v_out := v_out || jsonb_build_object('special_guests', v_list); end if;
    return v_out;
  end if;

  if v_type = 'PRE_CAJU_CAMAROTE' then
    v_arr := '[]'::jsonb;
    for d in select value from jsonb_array_elements(p_snap->'dates') order by value->>'event_date' loop
      continue when (d->>'event_date')::date < p_today or d->>'status' = 'HIDDEN';
      v_item := jsonb_build_object('date', d->>'event_date', 'status', d->>'status');
      if (d->>'current_lot') is not null then v_item := v_item || jsonb_build_object('lot', (d->>'current_lot')::int); end if;
      v_list := public._bot_types(p_snap, d->>'id', null, false);
      if jsonb_array_length(v_list) > 0 then v_item := v_item || jsonb_build_object('ticket_types', v_list); end if;
      v_list := public._bot_names(p_snap, p_today, 'ARTIST', d->>'id');
      if jsonb_array_length(v_list) > 0 then v_item := v_item || jsonb_build_object('artists', v_list); end if;
      v_list := public._bot_names(p_snap, p_today, 'SPECIAL_GUEST', d->>'id');
      if jsonb_array_length(v_list) > 0 then v_item := v_item || jsonb_build_object('special_guests', v_list); end if;
      v_list := public._bot_pay(p_snap, 'DATE', d->>'id');
      if jsonb_array_length(v_list) > 0 then v_item := v_item || jsonb_build_object('payments', v_list); end if;
      v_arr := v_arr || jsonb_build_array(v_item);
    end loop;
    if jsonb_array_length(v_arr) > 0 then v_out := v_out || jsonb_build_object('days', v_arr); end if;
  elsif v_type = 'PRE_CAJU_BLOCOS' then
    v_arr := '[]'::jsonb;
    for d in select value from jsonb_array_elements(p_snap->'dates') order by value->>'event_date' loop
      continue when (d->>'event_date')::date < p_today;
      v_list := '[]'::jsonb;
      for b in select value from jsonb_array_elements(p_snap->'blocks') where value->>'event_date_id' = d->>'id'
               and value->>'status' <> 'HIDDEN' and value->>'price' is not null order by (value->>'sort_order')::int, value->>'name' loop
        v_list := v_list || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('name', b->>'name', 'artist', b->>'artist',
          'lot', (b->>'current_lot')::int, 'price', (b->>'price')::numeric, 'status', b->>'status', 'purchase_url', nullif(b->>'purchase_url', ''))));
      end loop;
      if jsonb_array_length(v_list) > 0 then v_arr := v_arr || jsonb_build_array(jsonb_build_object('date', d->>'event_date', 'blocks', v_list)); end if;
    end loop;
    if jsonb_array_length(v_arr) > 0 then v_out := v_out || jsonb_build_object('blocks_by_day', v_arr); end if;
  else
    v_arr := '[]'::jsonb;
    for a in select value from jsonb_array_elements(p_snap->'areas') where value->>'status' <> 'HIDDEN'
             order by (value->>'sort_order')::int, value->>'name' loop
      v_item := jsonb_build_object('name', a->>'name', 'status', a->>'status');
      if (a->>'current_lot') is not null then v_item := v_item || jsonb_build_object('lot', (a->>'current_lot')::int); end if;
      v_list := public._bot_types(p_snap, null, a->>'id', false);
      if jsonb_array_length(v_list) > 0 then v_item := v_item || jsonb_build_object('ticket_types', v_list); end if;
      v_tmp := public._bot_types(p_snap, null, a->>'id', true);                -- Casadinha: só aparece se existe, ativa e com preço
      if jsonb_array_length(v_tmp) > 0 then v_item := v_item || jsonb_build_object('casadinha', v_tmp->0); end if;
      v_list := public._bot_pay(p_snap, 'AREA', a->>'id');
      if jsonb_array_length(v_list) > 0 then v_item := v_item || jsonb_build_object('payments', v_list); end if;
      v_arr := v_arr || jsonb_build_array(v_item);
    end loop;
    if jsonb_array_length(v_arr) > 0 then v_out := v_out || jsonb_build_object('areas', v_arr); end if;
    v_list := public._bot_names(p_snap, p_today, 'ARTIST', null);
    if jsonb_array_length(v_list) > 0 then v_out := v_out || jsonb_build_object('artists', v_list); end if;
    v_list := public._bot_names(p_snap, p_today, 'SPECIAL_GUEST', null);
    if jsonb_array_length(v_list) > 0 then v_out := v_out || jsonb_build_object('special_guests', v_list); end if;
  end if;

  -- pacotes: somente os que ainda são válidos (nenhum dia ou bloco expirado)
  v_arr := '[]'::jsonb;
  for pk in select value from jsonb_array_elements(p_snap->'packages') where value->>'status' <> 'HIDDEN' order by (value->>'sort_order')::int, value->>'name' loop
    v_ok := (jsonb_array_length(pk->'date_ids') + jsonb_array_length(pk->'block_ids')) > 0;
    for x in select value from jsonb_array_elements(pk->'date_ids') loop
      v_ok := v_ok and exists (select 1 from jsonb_array_elements(p_snap->'dates') dd where dd->>'id' = x #>> '{}' and (dd->>'event_date')::date >= p_today);
    end loop;
    for x in select value from jsonb_array_elements(pk->'block_ids') loop
      v_ok := v_ok and exists (select 1 from jsonb_array_elements(p_snap->'blocks') bb join jsonb_array_elements(p_snap->'dates') dd on dd->>'id' = bb->>'event_date_id'
                               where bb->>'id' = x #>> '{}' and (dd->>'event_date')::date >= p_today);
    end loop;
    continue when not v_ok;
    v_item := jsonb_build_object('name', pk->>'name', 'status', pk->>'status');
    if pk->>'price' is not null then v_item := v_item || jsonb_build_object('price', (pk->>'price')::numeric); end if;
    if jsonb_array_length(pk->'prices') > 0 then
      v_item := v_item || jsonb_build_object('prices', (select jsonb_agg(jsonb_build_object('name', q->>'name', 'category', q->>'category', 'amount', (q->>'amount')::numeric)
                                                         order by (q->>'sort_order')::int) from jsonb_array_elements(pk->'prices') q where (q->>'active')::boolean));
    end if;
    if jsonb_array_length(pk->'date_ids') > 0 then
      v_item := v_item || jsonb_build_object('dates', (select jsonb_agg(dd->>'event_date' order by dd->>'event_date') from jsonb_array_elements(p_snap->'dates') dd
                                                       where dd->'id' in (select value from jsonb_array_elements(pk->'date_ids'))));
    end if;
    if jsonb_array_length(pk->'block_ids') > 0 then
      v_item := v_item || jsonb_build_object('blocks', (select jsonb_agg(jsonb_build_object('name', bb->>'name', 'date', dd->>'event_date') order by dd->>'event_date', bb->>'name')
                                                        from jsonb_array_elements(p_snap->'blocks') bb join jsonb_array_elements(p_snap->'dates') dd on dd->>'id' = bb->>'event_date_id'
                                                        where bb->'id' in (select value from jsonb_array_elements(pk->'block_ids'))));
    end if;
    v_list := public._bot_pay(p_snap, 'PACKAGE', pk->>'id');
    if jsonb_array_length(v_list) > 0 then v_item := v_item || jsonb_build_object('payments', v_list); end if;
    v_arr := v_arr || jsonb_build_array(v_item);
  end loop;
  if jsonb_array_length(v_arr) > 0 then v_out := v_out || jsonb_build_object('packages', v_arr); end if;

  v_list := public._bot_pay(p_snap, 'EVENT', null);
  if jsonb_array_length(v_list) > 0 then v_out := v_out || jsonb_build_object('payments', v_list); end if;
  return v_out;
end $function$
;
CREATE OR REPLACE FUNCTION public.bot_preview_payload(p_today date, p_base text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not public.is_admin() then raise exception 'Sem permissão.'; end if;
  return public.bot_build_payload(public.compile_bot_content(), null, null, p_today, p_base);
end $function$
;
CREATE OR REPLACE FUNCTION public.bot_publish_status()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_pub record; v_has boolean; v_now jsonb; items text[] := '{}'; x jsonb; y jsonb; v_old jsonb; k text; nm text;
begin
  if not public.is_admin() then raise exception 'Sem permissão.'; end if;
  select p.number, p.published_at, p.published_by_name, p.content into v_pub
    from public.bot_publication bp join public.publications p on p.id = bp.publication_id where bp.status = 'PUBLISHED';
  v_has := found;
  v_now := public.compile_bot_content();
  if not v_has then
    if jsonb_array_length(v_now->'events') > 0 then items := array_append(items, 'Nada foi publicado ainda'::text); end if;
    return jsonb_build_object('published', null, 'pending', array_length(items, 1) is not null, 'items', to_jsonb(items), 'can_publish', public.can_publish_now());
  end if;
  for x in select value from jsonb_array_elements(v_now->'events') loop
    nm := x#>>'{snapshot,event,shown_name}';
    v_old := null;
    select y2->'snapshot' into v_old from jsonb_array_elements(v_pub.content->'events') y2 where y2->>'event_id' = x->>'event_id';
    if v_old is null then items := array_append(items, nm || ' — novo no bot');
    elsif v_old <> x->'snapshot' then items := array_append(items, nm || ' — alterado'); end if;
  end loop;
  for y in select value from jsonb_array_elements(v_pub.content->'events') loop
    if not exists (select 1 from jsonb_array_elements(v_now->'events') z where z->>'event_id' = y->>'event_id') then
      items := array_append(items, (y#>>'{snapshot,event,shown_name}') || ' — removido do bot (inativo)');
    end if;
  end loop;
  if v_now#>'{settings,messages}' <> v_pub.content#>'{settings,messages}' then items := array_append(items, 'Mensagens do bot — alteradas'::text); end if;
  if v_now#>'{settings,support}' <> v_pub.content#>'{settings,support}' then items := array_append(items, 'Suporte Compras Online — alterado'::text); end if;
  if v_now#>'{settings,attendance}' <> v_pub.content#>'{settings,attendance}' then items := array_append(items, 'Horário de atendimento — alterado'::text); end if;
  return jsonb_build_object('published', jsonb_build_object('number', v_pub.number, 'at', v_pub.published_at, 'by', v_pub.published_by_name),
    'pending', array_length(items, 1) is not null, 'items', to_jsonb(items), 'can_publish', public.can_publish_now());
end $function$
;
CREATE OR REPLACE FUNCTION public.bot_report_status(p jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_status text; v_phone text; v_qr text;
begin
  if p is null or jsonb_typeof(p) <> 'object' then raise exception 'Status inválido.'; end if;
  v_status := coalesce(p->>'whatsapp_status', 'unknown');
  if v_status not in ('connected', 'connecting', 'reconnecting', 'waiting_qr', 'logged_out',
                      'disconnected', 'disconnecting', 'error') then v_status := 'unknown'; end if;
  v_phone := p->>'phone';
  if v_phone is null or v_phone !~ '^[0-9]{2,6}•{2,8}[0-9]{2,4}$' then v_phone := null; end if;   -- só aceita mascarado
  if v_status = 'waiting_qr' and length(p->>'qr') between 20 and 600 then v_qr := p->>'qr'; end if;   -- fora de waiting_qr, apaga o QR

  update public.bot_status set
    whatsapp_status = v_status,
    connected = (v_status = 'connected'),
    phone_masked = v_phone,
    published_version = case when p->>'published_version' ~ '^[0-9]{1,9}$' then (p->>'published_version')::int end,
    degraded = coalesce(p->>'degraded', '') = 'true',
    uptime_seconds = case when p->>'uptime_seconds' ~ '^[0-9]{1,9}$' then (p->>'uptime_seconds')::int end,
    last_connection = public._bot_ts(p->>'last_connection'),
    last_disconnect = public._bot_ts(p->>'last_disconnect'),
    qr_at = case when v_qr is null then null when v_qr = qr_code then qr_at else now() end,   -- reenvio do mesmo QR não renova a validade
    qr_code = v_qr,
    last_seen = now(),
    updated_at = now()
  where singleton;
end $function$
;
CREATE OR REPLACE FUNCTION public.build_event_snapshot(p_event uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare e record; first_date date;
begin
  select * into e from public.events where id = p_event;
  if not found then raise exception 'Evento não encontrado.'; end if;
  select min(event_date) into first_date from public.event_dates where event_id = p_event;
  return jsonb_build_object(
    'schema', 1,
    'event', jsonb_build_object('id', e.id, 'base_name', e.base_name, 'display_name', e.display_name,
      'shown_name', coalesce(e.display_name, case when e.type in ('PRE_CAJU_CAMAROTE','PRE_CAJU_BLOCOS') and first_date is not null
                                                  then e.base_name || ' ' || extract(year from first_date)::int else e.base_name end),
      'type', e.type, 'status', e.status, 'location', e.location, 'purchase_url', e.purchase_url,
      'description', e.description, 'artwork_path', e.artwork_path, 'send_artwork_whatsapp', e.send_artwork_whatsapp),
    'dates', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'event_date', d.event_date, 'start_time', d.start_time,
        'status', d.status, 'sort_order', d.sort_order, 'current_lot', d.current_lot) order by d.event_date, d.id)
        from public.event_dates d where d.event_id = p_event), '[]'::jsonb),
    'areas', coalesce((select jsonb_agg(jsonb_build_object('id', a.id, 'name', a.name, 'current_lot', a.current_lot,
        'status', a.status, 'sort_order', a.sort_order) order by a.sort_order, a.name, a.id)
        from public.event_areas a where a.event_id = p_event), '[]'::jsonb),
    'ticket_types', coalesce((select jsonb_agg(jsonb_build_object('id', t.id, 'area_id', t.area_id, 'event_date_id', t.event_date_id,
        'name', t.name, 'category', t.category, 'quantity_per_purchase', t.quantity_per_purchase, 'active', t.active,
        'sort_order', t.sort_order, 'price', (select p.amount::text from public.ticket_prices p where p.ticket_type_id = t.id and p.active))
        order by t.sort_order, t.name, t.id) from public.ticket_types t where t.event_id = p_event), '[]'::jsonb),
    'artists', coalesce((select jsonb_agg(jsonb_build_object('id', ea.id, 'event_date_id', ea.event_date_id, 'name', ar.name,
        'participation_type', ea.participation_type, 'sort_order', ea.sort_order) order by ea.sort_order, ar.name, ea.id)
        from public.event_artists ea join public.artists ar on ar.id = ea.artist_id where ea.event_id = p_event), '[]'::jsonb),
    'blocks', coalesce((select jsonb_agg(jsonb_build_object('id', b.id, 'event_date_id', b.event_date_id, 'name', b.name,
        'artist', (select ar.name from public.artists ar where ar.id = b.artist_id), 'current_lot', b.current_lot,
        'price', b.price::text, 'status', b.status, 'purchase_url', b.purchase_url, 'sort_order', b.sort_order)
        order by b.sort_order, b.name, b.id) from public.blocks b where b.event_id = p_event), '[]'::jsonb),
    'packages', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'name', k.name, 'status', k.status, 'price', k.price::text,
        'sort_order', k.sort_order,
        'date_ids', coalesce((select jsonb_agg(pd.event_date_id order by pd.event_date_id) from public.package_dates pd where pd.package_id = k.id), '[]'::jsonb),
        'block_ids', coalesce((select jsonb_agg(pb.block_id order by pb.block_id) from public.package_blocks pb where pb.package_id = k.id), '[]'::jsonb),
        'prices', coalesce((select jsonb_agg(jsonb_build_object('name', pp.name, 'category', pp.category, 'amount', pp.amount::text,
            'active', pp.active, 'sort_order', pp.sort_order) order by pp.sort_order, pp.name) from public.package_prices pp where pp.package_id = k.id), '[]'::jsonb))
        order by k.sort_order, k.name, k.id) from public.packages k where k.event_id = p_event), '[]'::jsonb),
    'payments', coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'scope_type', c.scope_type, 'scope_id', c.scope_id,
        'name', c.name, 'payment_method', c.payment_method, 'card_group', c.card_group, 'max_installments', c.max_installments,
        'cash_only', c.cash_only, 'has_surcharge', c.has_surcharge, 'surcharge_text', c.surcharge_text, 'active', c.active,
        'sort_order', c.sort_order) order by c.sort_order, c.name, c.id)
        from public.payment_conditions c where c.event_id = p_event), '[]'::jsonb)
  );
end $function$
;
CREATE OR REPLACE FUNCTION public.can_publish_now()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select exists (select 1 from public.profiles where user_id = auth.uid() and active
                  and (role = 'ADMIN_MASTER' or can_publish)) $function$
;
CREATE OR REPLACE FUNCTION public.cleanup_payment_scope()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  delete from public.payment_conditions where scope_id = old.id;
  return old;
end $function$
;
CREATE OR REPLACE FUNCTION public.commit_event_version(p_event uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_snap jsonb; v_hash text; v_last public.event_versions; v_has boolean; v_summary text; v_row public.event_versions;
begin
  if not public.is_admin() then raise exception 'Sem permissão.'; end if;
  perform 1 from public.events where id = p_event for update;      -- serializa salvamentos do mesmo evento
  if not found then raise exception 'Evento não encontrado.'; end if;
  v_snap := public.build_event_snapshot(p_event);
  v_hash := md5(v_snap::text);
  select * into v_last from public.event_versions where event_id = p_event order by version_number desc limit 1;
  v_has := found;
  if v_has and v_last.content_hash = v_hash then
    return jsonb_build_object('created', false, 'version_id', v_last.id, 'seq', v_last.seq, 'version_number', v_last.version_number);
  end if;
  v_summary := case when v_has then public.snapshot_diff_summary(v_last.snapshot, v_snap) else 'Primeira versão' end;
  v_row := public._create_event_version(p_event, v_snap, v_hash, v_summary, null);
  return jsonb_build_object('created', true, 'version_id', v_row.id, 'seq', v_row.seq, 'version_number', v_row.version_number, 'summary', v_summary);
end $function$
;
CREATE OR REPLACE FUNCTION public.compile_bot_content()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_events jsonb;
begin
  select coalesce(jsonb_agg(jsonb_build_object('event_id', e.id, 'snapshot', public.build_event_snapshot(e.id)) order by e.id), '[]'::jsonb)
    into v_events from public.events e where e.status <> 'INATIVO';
  return jsonb_build_object('schema', 1, 'events', v_events, 'settings', jsonb_build_object(
    'messages',   coalesce((select value from public.bot_settings where key = 'bot.messages'), '{}'::jsonb),
    'support',    coalesce((select value from public.bot_settings where key = 'bot.support'), '{}'::jsonb),
    'attendance', coalesce((select value from public.bot_settings where key = 'bot.attendance'), '{}'::jsonb)));
end $function$
;
CREATE OR REPLACE FUNCTION public.copy_day_setup(p_from uuid, p_to uuid[])
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_event uuid;
  v_to    uuid;
  r       record;
  v_new   uuid;
  v_count int := 0;
begin
  if not public.is_admin() then
    raise exception 'Sem permissão para copiar a configuração do dia.'
      using errcode = '42501';
  end if;

  select event_id into v_event from public.event_dates where id = p_from;
  if v_event is null then
    raise exception 'Dia de origem não encontrado (id %).', p_from
      using errcode = 'P0002';
  end if;

  foreach v_to in array coalesce(p_to, '{}'::uuid[]) loop
    if v_to = p_from then continue; end if;

    if not exists (
      select 1 from public.event_dates where id = v_to and event_id = v_event
    ) then
      raise exception 'O dia de destino % não pertence a este evento.', v_to
        using errcode = '22023';
    end if;

    for r in
      select * from public.ticket_types
       where event_date_id = p_from and area_id is null
       order by sort_order
    loop
      if not exists (
        select 1 from public.ticket_types
         where event_date_id = v_to
           and area_id is null
           and lower(btrim(name)) = lower(btrim(r.name))
      ) then
        insert into public.ticket_types
          (event_id, event_date_id, name, category, quantity_per_purchase, active, sort_order)
        values
          (v_event, v_to, r.name, r.category, r.quantity_per_purchase, r.active, r.sort_order)
        returning id into v_new;

        insert into public.ticket_prices (ticket_type_id, amount)
        select v_new, amount
          from public.ticket_prices
         where ticket_type_id = r.id and active;

        v_count := v_count + 1;
      end if;
    end loop;
  end loop;

  return v_count;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.debug_save_event_day(p_day_id uuid, p_lot integer, p_status sale_status, p_types jsonb, p_artists jsonb)
 RETURNS text
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin
  perform public.save_event_day(p_day_id, p_lot, p_status, p_types, p_artists);
  return 'OK: dia salvo com sucesso.';
exception when others then
  return format('ERRO [%s]: %s', sqlstate, sqlerrm);
end;
$function$
;
CREATE OR REPLACE FUNCTION public.event_is_eligible(p_event uuid, p_today date DEFAULT app_today())
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select coalesce(
     (select e.status in ('ATIVO','EM_BREVE') and public.event_next_valid_date(e.id, p_today) is not null
      from public.events e where e.id = p_event), false) $function$
;
CREATE OR REPLACE FUNCTION public.event_next_valid_date(p_event uuid, p_today date DEFAULT app_today())
 RETURNS date
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select min(event_date) from public.event_dates where event_id = p_event and event_date >= p_today $function$
;
CREATE OR REPLACE FUNCTION public.event_versions_immutable()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$ begin raise exception 'Versões do histórico não podem ser alteradas nem apagadas.'; end $function$
;
CREATE OR REPLACE FUNCTION public.events_type_immutable()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if new.type <> old.type then raise exception 'O tipo do evento não pode ser alterado.'; end if;
  return new;
end $function$
;
-- O QR conecta o WhatsApp da empresa: só o Master ativo lê, e só enquanto vale (60 s).
CREATE OR REPLACE FUNCTION public.get_bot_qr()
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not public.is_master() then raise exception 'Sem permissão.'; end if;
  return (select s.qr_code from public.bot_status s where s.singleton and s.qr_at > now() - interval '60 seconds');
end $function$
;
CREATE OR REPLACE FUNCTION public.get_bot_status()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v jsonb;
begin
  if not public.is_admin() then raise exception 'Sem permissão.'; end if;
  select jsonb_build_object(
      'whatsapp_status', s.whatsapp_status,
      'connected', s.connected,
      'phone', s.phone_masked,
      'bot_version', s.published_version,
      'degraded', s.degraded,
      'uptime_seconds', s.uptime_seconds,
      'last_connection', s.last_connection,
      'last_disconnect', s.last_disconnect,
      'last_seen', s.last_seen,
      'age_seconds', case when s.last_seen is null then null
                          else greatest(0, floor(extract(epoch from (now() - s.last_seen))))::int end,
      'published_version', (select pb.number from public.bot_publication bp
                              join public.publications pb on pb.id = bp.publication_id
                             where bp.status = 'PUBLISHED' limit 1))
    into v from public.bot_status s where s.singleton;
  return coalesce(v, jsonb_build_object('whatsapp_status', 'unknown', 'connected', false, 'age_seconds', null));
end $function$
;
CREATE OR REPLACE FUNCTION public.is_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select exists (select 1 from public.profiles where user_id = auth.uid() and active) $function$
;
CREATE OR REPLACE FUNCTION public.is_master()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select exists (select 1 from public.profiles where user_id = auth.uid() and active and role = 'ADMIN_MASTER') $function$
;
CREATE OR REPLACE FUNCTION public.log_audit(p_action text, p_entity text DEFAULT NULL::text, p_entity_id text DEFAULT NULL::text, p_details jsonb DEFAULT '{}'::jsonb)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ insert into public.audit_log(user_id, action, entity, entity_id, details)
   select auth.uid(), p_action, p_entity, p_entity_id, p_details where public.is_admin() $function$
;
CREATE OR REPLACE FUNCTION public.package_is_eligible(p_package uuid, p_today date DEFAULT app_today())
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select exists (select 1 from public.packages p where p.id = p_package and p.status <> 'HIDDEN')
   and (exists (select 1 from public.package_dates where package_id = p_package)
        or exists (select 1 from public.package_blocks where package_id = p_package))
   and not exists (select 1 from public.package_dates pd join public.event_dates d on d.id = pd.event_date_id
                   where pd.package_id = p_package and d.event_date < p_today)
   and not exists (select 1 from public.package_blocks pb join public.blocks b on b.id = pb.block_id
                   join public.event_dates d on d.id = b.event_date_id
                   where pb.package_id = p_package and d.event_date < p_today) $function$
;
CREATE OR REPLACE FUNCTION public.payment_condition_label(p_cash_only boolean, p_max integer, p_surcharge boolean)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
  select case when p_cash_only then 'à vista'
              when p_surcharge then 'até ' || p_max || 'x'
              else 'até ' || p_max || 'x sem juros' end
$function$
;
CREATE OR REPLACE FUNCTION public.publications_immutable()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$ begin raise exception 'Publicações não podem ser alteradas nem apagadas.'; end $function$
;
CREATE OR REPLACE FUNCTION public.publish_to_bot()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_content jsonb; v_hash text; v_cur record; v_manifest jsonb := '{}'::jsonb; e record; r jsonb; v_pub public.publications; v_name text; v_n int;
begin
  if not public.can_publish_now() then raise exception 'Você não tem permissão para publicar no bot.'; end if;   -- validado no banco, não só no botão
  perform pg_advisory_xact_lock(hashtext('pointbot_publish'));
  for e in select id from public.events where status <> 'INATIVO' loop      -- garante que todo evento tem versão registrada
    r := public.commit_event_version(e.id);
    v_manifest := v_manifest || jsonb_build_object(e.id::text, r->>'version_id');
  end loop;
  v_content := public.compile_bot_content();
  v_hash := md5(v_content::text);
  select p.number, p.content_hash into v_cur from public.bot_publication bp join public.publications p on p.id = bp.publication_id where bp.status = 'PUBLISHED';
  if found and v_cur.content_hash = v_hash then
    return jsonb_build_object('published', false, 'same', true, 'number', v_cur.number);
  end if;
  v_n := jsonb_array_length(v_content->'events');
  select name into v_name from public.profiles where user_id = auth.uid();
  insert into public.publications (content, content_hash, versions, summary, published_by, published_by_name)
    values (v_content, v_hash, v_manifest, v_n || ' evento(s) no bot', auth.uid(), v_name) returning * into v_pub;
  update public.bot_publication set publication_id = v_pub.id, status = 'PUBLISHED', published_at = v_pub.published_at,
         published_by = auth.uid(), updated_at = now() where singleton;
  insert into public.audit_log (user_id, action, entity, entity_id, details)
    values (auth.uid(), 'bot_published', 'publication', v_pub.id::text, jsonb_build_object('number', v_pub.number, 'events', v_n));
  return jsonb_build_object('published', true, 'number', v_pub.number, 'published_at', v_pub.published_at);
end $function$
;
CREATE OR REPLACE FUNCTION public.restore_event_version(p_version_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v public.event_versions; s jsonb; ev uuid; v_snap jsonb; v_hash text; v_row public.event_versions; v_summary text;
begin
  if not public.is_master() then raise exception 'Somente o administrador Master pode restaurar versões.'; end if;
  select * into v from public.event_versions where id = p_version_id;
  if not found then raise exception 'Versão não encontrada.'; end if;
  s := v.snapshot; ev := v.event_id;
  if coalesce((s->>'schema')::int, 0) <> 1 then raise exception 'Formato de versão não suportado.'; end if;
  perform 1 from public.events where id = ev for update;

  if md5(public.build_event_snapshot(ev)::text) = v.content_hash then
    return jsonb_build_object('created', false, 'same', true, 'seq', v.seq);
  end if;

  delete from public.payment_conditions where event_id = ev;
  delete from public.packages where event_id = ev;
  delete from public.event_artists where event_id = ev;
  delete from public.ticket_types where event_id = ev;
  delete from public.blocks where event_id = ev;
  delete from public.event_areas where event_id = ev;
  delete from public.event_dates where event_id = ev;

  update public.events set base_name = s#>>'{event,base_name}', display_name = s#>>'{event,display_name}',
         status = (s#>>'{event,status}')::public.event_status, location = s#>>'{event,location}',
         purchase_url = s#>>'{event,purchase_url}', description = s#>>'{event,description}',
         artwork_path = s#>>'{event,artwork_path}', send_artwork_whatsapp = (s#>>'{event,send_artwork_whatsapp}')::boolean
   where id = ev;

  insert into public.event_dates (id, event_id, event_date, start_time, status, sort_order, current_lot)
    select (x->>'id')::uuid, ev, (x->>'event_date')::date, (x->>'start_time')::time, (x->>'status')::public.sale_status,
           (x->>'sort_order')::int, (x->>'current_lot')::int from jsonb_array_elements(s->'dates') x;
  insert into public.event_areas (id, event_id, name, current_lot, status, sort_order)
    select (x->>'id')::uuid, ev, x->>'name', (x->>'current_lot')::int, (x->>'status')::public.sale_status, (x->>'sort_order')::int
      from jsonb_array_elements(s->'areas') x;
  insert into public.ticket_types (id, event_id, area_id, event_date_id, name, category, quantity_per_purchase, active, sort_order)
    select (x->>'id')::uuid, ev, (x->>'area_id')::uuid, (x->>'event_date_id')::uuid, x->>'name', (x->>'category')::public.ticket_category,
           (x->>'quantity_per_purchase')::int, (x->>'active')::boolean, (x->>'sort_order')::int from jsonb_array_elements(s->'ticket_types') x;
  insert into public.ticket_prices (ticket_type_id, amount)
    select (x->>'id')::uuid, (x->>'price')::numeric from jsonb_array_elements(s->'ticket_types') x where x->>'price' is not null;

  insert into public.artists (name)
    select distinct btrim(n) from (select x->>'name' n from jsonb_array_elements(s->'artists') x
                                   union all select x->>'artist' from jsonb_array_elements(s->'blocks') x) q
     where n is not null and btrim(n) <> '' on conflict (lower(btrim(name))) do nothing;
  insert into public.event_artists (id, event_id, event_date_id, artist_id, participation_type, sort_order)
    select (x->>'id')::uuid, ev, (x->>'event_date_id')::uuid,
           (select a.id from public.artists a where lower(btrim(a.name)) = lower(btrim(x->>'name'))),
           (x->>'participation_type')::public.participation_type, (x->>'sort_order')::int from jsonb_array_elements(s->'artists') x;
  insert into public.blocks (id, event_id, event_date_id, name, artist_id, current_lot, price, status, purchase_url, sort_order)
    select (x->>'id')::uuid, ev, (x->>'event_date_id')::uuid, x->>'name',
           (select a.id from public.artists a where lower(btrim(a.name)) = lower(btrim(x->>'artist'))),
           (x->>'current_lot')::int, (x->>'price')::numeric, (x->>'status')::public.sale_status, x->>'purchase_url', (x->>'sort_order')::int
      from jsonb_array_elements(s->'blocks') x;

  insert into public.packages (id, event_id, name, status, price, sort_order)
    select (x->>'id')::uuid, ev, x->>'name', (x->>'status')::public.sale_status, (x->>'price')::numeric, (x->>'sort_order')::int
      from jsonb_array_elements(s->'packages') x;
  insert into public.package_dates (package_id, event_date_id)
    select (p->>'id')::uuid, d::uuid from jsonb_array_elements(s->'packages') p, jsonb_array_elements_text(p->'date_ids') d;
  insert into public.package_blocks (package_id, block_id)
    select (p->>'id')::uuid, b::uuid from jsonb_array_elements(s->'packages') p, jsonb_array_elements_text(p->'block_ids') b;
  insert into public.package_prices (package_id, name, category, amount, active, sort_order)
    select (p->>'id')::uuid, pr->>'name', (pr->>'category')::public.ticket_category, (pr->>'amount')::numeric,
           coalesce((pr->>'active')::boolean, true), (pr->>'sort_order')::int
      from jsonb_array_elements(s->'packages') p, jsonb_array_elements(p->'prices') pr;

  insert into public.payment_conditions (id, event_id, scope_type, scope_id, name, payment_method, card_group, max_installments,
                                         cash_only, has_surcharge, surcharge_text, active, sort_order)
    select (x->>'id')::uuid, ev, (x->>'scope_type')::public.payment_scope, (x->>'scope_id')::uuid, x->>'name', x->>'payment_method',
           x->>'card_group', (x->>'max_installments')::int, (x->>'cash_only')::boolean, (x->>'has_surcharge')::boolean,
           x->>'surcharge_text', (x->>'active')::boolean, (x->>'sort_order')::int from jsonb_array_elements(s->'payments') x;

  v_snap := public.build_event_snapshot(ev);
  v_hash := md5(v_snap::text);
  if v_hash <> v.content_hash then raise exception 'Falha ao restaurar: o conteúdo restaurado difere da versão.'; end if;  -- desfaz tudo
  v_summary := 'Restaurou a versão #' || v.seq || ' (v' || v.version_number || ')';
  v_row := public._create_event_version(ev, v_snap, v_hash, v_summary, v.id);
  insert into public.audit_log (user_id, action, entity, entity_id, details)
    values (auth.uid(), 'event_version_restored', 'event_version', v.id::text,
            jsonb_build_object('event_id', ev, 'restored_seq', v.seq, 'new_seq', v_row.seq));
  return jsonb_build_object('created', true, 'version_id', v_row.id, 'seq', v_row.seq, 'version_number', v_row.version_number, 'summary', v_summary);
end $function$
;
CREATE OR REPLACE FUNCTION public.rls_auto_enable()
 RETURNS event_trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  cmd record;
  tbl name;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        SELECT c.relname INTO tbl FROM pg_catalog.pg_class c WHERE c.oid = cmd.objid;
        EXECUTE format('alter table if exists %I.%I enable row level security', cmd.schema_name, tbl);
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
$function$
;
CREATE OR REPLACE FUNCTION public.save_bot_setting(p_key text, p_value jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare k text; v_old jsonb; v_new jsonb := p_value; t text; i int; part text; v_phone text;
  v_msg_keys text[] := array['welcome','invalid_option','coming_soon','sold_out','buy_online','online_support','talk_to_attendant','closing'];
begin
  if p_key not in ('bot.messages', 'bot.support', 'bot.attendance') then raise exception 'Configuração desconhecida.'; end if;
  if p_key = 'bot.messages' then
    if not public.is_admin() then raise exception 'Sem permissão.'; end if;
  elsif not public.is_master() then raise exception 'Somente o administrador Master altera esta configuração.'; end if;
  if jsonb_typeof(p_value) <> 'object' then raise exception 'Formato inválido.'; end if;

  if p_key = 'bot.messages' then
    for k in select jsonb_object_keys(p_value) loop
      if not (k = any (v_msg_keys)) then raise exception using message = 'Mensagem desconhecida: ' || k; end if;
    end loop;
    foreach k in array v_msg_keys loop
      if coalesce(jsonb_typeof(p_value->k), '') <> 'string' or btrim(coalesce(p_value->>k, '')) = '' then raise exception using message = 'A mensagem ' || k || ' não pode ficar vazia.'; end if;
      if length(p_value->>k) > 2000 then raise exception using message = 'A mensagem ' || k || ' passa de 2000 caracteres.'; end if;
    end loop;
    v_new := (select jsonb_object_agg(k2, btrim(p_value->>k2)) from unnest(v_msg_keys) k2);
  elsif p_key = 'bot.support' then
    if btrim(coalesce(p_value->>'title', '')) = '' then raise exception 'Informe o título do suporte.'; end if;
    v_phone := regexp_replace(coalesce(p_value->>'phone', ''), '[^0-9]', '', 'g');
    if (p_value->>'active') is null or jsonb_typeof(p_value->'active') <> 'boolean' then raise exception 'Informe se o suporte está ativo.'; end if;
    if (p_value->>'active')::boolean and (length(v_phone) < 10 or length(v_phone) > 15) then
      raise exception 'Informe o telefone do suporte (com DDD) para ativá-lo.'; end if;
    if v_phone <> '' and (length(v_phone) < 10 or length(v_phone) > 15) then raise exception 'Telefone inválido.'; end if;
    v_new := jsonb_build_object('title', btrim(p_value->>'title'), 'name', btrim(coalesce(p_value->>'name', '')), 'phone', v_phone,
      'message', btrim(coalesce(p_value->>'message', '')), 'initial_message', btrim(coalesce(p_value->>'initial_message', '')),
      'active', (p_value->>'active')::boolean);
  else
    foreach part in array array['mon_sat', 'sun_holiday'] loop
      if coalesce(p_value->part->>'start', '') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' or coalesce(p_value->part->>'end', '') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' then
        raise exception 'Horário inválido. Use o formato HH:MM.'; end if;
      if (p_value->part->>'start') >= (p_value->part->>'end') then raise exception 'O horário de início deve ser antes do fim.'; end if;
    end loop;
    v_new := jsonb_build_object('mon_sat', jsonb_build_object('start', p_value->'mon_sat'->>'start', 'end', p_value->'mon_sat'->>'end'),
      'sun_holiday', jsonb_build_object('start', p_value->'sun_holiday'->>'start', 'end', p_value->'sun_holiday'->>'end'));
  end if;

  select value into v_old from public.bot_settings where key = p_key;
  if v_old is not null and v_old = v_new then return jsonb_build_object('changed', false); end if;
  insert into public.bot_settings (key, value) values (p_key, v_new)
    on conflict (key) do update set value = excluded.value;
  insert into public.audit_log (user_id, action, entity, entity_id, details)
    values (auth.uid(), 'bot_setting_saved', 'bot_setting', p_key, '{}'::jsonb);
  return jsonb_build_object('changed', true);
end $function$
;
CREATE OR REPLACE FUNCTION public.save_day_blocks(p_day_id uuid, p_blocks jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
declare
  v_event uuid; v_items jsonb; v_n int; i int; v_row jsonb; v_keep uuid[]; v_id uuid;
  v_name text; v_artist uuid; v_aname text; v_price numeric; v_lot int;
begin
  if not public.is_admin() then raise exception 'Sem permissão.'; end if;
  select event_id into v_event from public.event_dates where id = p_day_id;
  if v_event is null then raise exception 'Dia não encontrado.'; end if;

  v_items := case when jsonb_typeof(p_blocks) = 'array' then p_blocks else '[]'::jsonb end;
  v_n := jsonb_array_length(v_items);
  v_keep := '{}'::uuid[];
  for i in 0 .. v_n - 1 loop
    if nullif(v_items->i->>'id', '') is not null then v_keep := v_keep || (v_items->i->>'id')::uuid; end if;
  end loop;
  delete from public.blocks where event_date_id = p_day_id and id <> all (v_keep);

  for i in 0 .. v_n - 1 loop
    v_row := v_items->i;
    v_name := btrim(coalesce(v_row->>'name', ''));
    if v_name = '' then raise exception 'Informe o nome de todos os blocos.'; end if;
    v_price := nullif(v_row->>'price', '')::numeric;
    if v_price is not null and v_price < 0 then raise exception 'Preço inválido.'; end if;
    v_lot := nullif(v_row->>'lot', '')::int;
    if v_lot is not null and v_lot < 1 then raise exception 'Lote inválido.'; end if;
    v_aname := btrim(coalesce(v_row->>'artist', ''));
    v_artist := null;
    if v_aname <> '' then
      insert into public.artists (name) values (v_aname) on conflict (lower(btrim(name))) do nothing;
      select id into v_artist from public.artists where lower(btrim(name)) = lower(v_aname);
    end if;
    v_id := nullif(v_row->>'id', '')::uuid;
    if v_id is not null then
      update public.blocks
         set name = v_name, artist_id = v_artist, current_lot = v_lot, price = round(v_price, 2),
             status = coalesce(v_row->>'status', 'ON_SALE')::public.sale_status,
             purchase_url = nullif(btrim(coalesce(v_row->>'url', '')), ''), sort_order = i
       where id = v_id and event_date_id = p_day_id;
      if not found then raise exception 'Bloco não encontrado.'; end if;
    else
      insert into public.blocks (event_id, event_date_id, name, artist_id, current_lot, price, status, purchase_url, sort_order)
      values (v_event, p_day_id, v_name, v_artist, v_lot, round(v_price, 2),
              coalesce(v_row->>'status', 'ON_SALE')::public.sale_status,
              nullif(btrim(coalesce(v_row->>'url', '')), ''), i);
    end if;
  end loop;
end $function$
;
CREATE OR REPLACE FUNCTION public.save_event_areas(p_event uuid, p_areas jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
declare
  v_type public.event_type; v_items jsonb; v_n int; i int; j int; v_row jsonb; v_keep uuid[]; v_del uuid[]; v_area uuid;
  v_name text; v_lot int; v_types jsonb; v_t jsonb; v_tkeep uuid[]; v_tid uuid; v_tname text; v_price numeric;
  v_cat public.ticket_category; v_qty int;
begin
  if not public.is_admin() then raise exception 'Sem permissão.'; end if;
  select type into v_type from public.events where id = p_event;
  if v_type is null then raise exception 'Evento não encontrado.'; end if;
  if v_type <> 'EVENTO_EXTERNO' then raise exception 'Áreas só existem em Evento Externo.'; end if;

  v_items := case when jsonb_typeof(p_areas) = 'array' then p_areas else '[]'::jsonb end;
  v_n := jsonb_array_length(v_items);
  v_keep := '{}'::uuid[];
  for i in 0 .. v_n - 1 loop
    if nullif(v_items->i->>'id', '') is not null then v_keep := v_keep || (v_items->i->>'id')::uuid; end if;
  end loop;

  -- áreas removidas levam junto seus ingressos e as condições de pagamento exclusivas dela
  select coalesce(array_agg(id), '{}'::uuid[]) into v_del from public.event_areas where event_id = p_event and id <> all (v_keep);
  delete from public.payment_conditions where scope_type = 'AREA' and scope_id = any (v_del);
  delete from public.ticket_types where area_id = any (v_del);
  delete from public.event_areas where id = any (v_del);

  for i in 0 .. v_n - 1 loop
    v_row := v_items->i;
    v_name := btrim(coalesce(v_row->>'name', ''));
    if v_name = '' then raise exception 'Informe o nome de todas as áreas.'; end if;
    v_lot := nullif(v_row->>'lot', '')::int;
    if v_lot is not null and v_lot < 1 then raise exception 'Lote inválido.'; end if;
    v_area := nullif(v_row->>'id', '')::uuid;
    if v_area is not null then
      update public.event_areas
         set name = v_name, current_lot = v_lot, status = coalesce(v_row->>'status', 'ON_SALE')::public.sale_status, sort_order = i
       where id = v_area and event_id = p_event;
      if not found then raise exception 'Área não encontrada.'; end if;
    else
      insert into public.event_areas (event_id, name, current_lot, status, sort_order)
      values (p_event, v_name, v_lot, coalesce(v_row->>'status', 'ON_SALE')::public.sale_status, i)
      returning id into v_area;
    end if;

    v_types := case when jsonb_typeof(v_row->'types') = 'array' then v_row->'types' else '[]'::jsonb end;
    v_tkeep := '{}'::uuid[];
    for j in 0 .. jsonb_array_length(v_types) - 1 loop
      if nullif(v_types->j->>'id', '') is not null then v_tkeep := v_tkeep || (v_types->j->>'id')::uuid; end if;
    end loop;
    delete from public.ticket_types where area_id = v_area and id <> all (v_tkeep);

    for j in 0 .. jsonb_array_length(v_types) - 1 loop
      v_t := v_types->j;
      v_tname := btrim(coalesce(v_t->>'name', ''));
      if v_tname = '' then raise exception 'Informe o nome de todos os tipos de ingresso.'; end if;
      v_price := nullif(v_t->>'price', '')::numeric;
      if v_price is not null and v_price < 0 then raise exception 'Preço inválido.'; end if;
      v_cat := coalesce(v_t->>'category', 'CUSTOM')::public.ticket_category;
      v_qty := case when v_cat = 'CASADINHA' then 2 else coalesce((v_t->>'quantity')::int, 1) end;
      v_tid := nullif(v_t->>'id', '')::uuid;
      if v_tid is not null then
        update public.ticket_types set name = v_tname, category = v_cat, quantity_per_purchase = v_qty, sort_order = j
         where id = v_tid and area_id = v_area;
        if not found then raise exception 'Tipo de ingresso não encontrado.'; end if;
      else
        insert into public.ticket_types (event_id, area_id, name, category, quantity_per_purchase, sort_order)
        values (p_event, v_area, v_tname, v_cat, v_qty, j) returning id into v_tid;
      end if;
      if v_price is null then
        delete from public.ticket_prices where ticket_type_id = v_tid;
      else
        update public.ticket_prices set amount = round(v_price, 2) where ticket_type_id = v_tid and active;
        if not found then insert into public.ticket_prices (ticket_type_id, amount) values (v_tid, round(v_price, 2)); end if;
      end if;
    end loop;
  end loop;
end $function$
;
CREATE OR REPLACE FUNCTION public.save_event_artists(p_event uuid, p_artists jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
declare
  v_type public.event_type; v_items jsonb; v_n int; i int; v_row jsonb; v_keep uuid[]; v_id uuid;
  v_name text; v_artist uuid; v_pt public.participation_type;
begin
  if not public.is_admin() then raise exception 'Sem permissão.'; end if;
  select type into v_type from public.events where id = p_event;
  if v_type is null then raise exception 'Evento não encontrado.'; end if;
  if v_type <> 'EVENTO_EXTERNO' then raise exception 'Use as atrações de cada dia neste tipo de evento.'; end if;

  v_items := case when jsonb_typeof(p_artists) = 'array' then p_artists else '[]'::jsonb end;
  v_n := jsonb_array_length(v_items);
  v_keep := '{}'::uuid[];
  for i in 0 .. v_n - 1 loop
    if nullif(v_items->i->>'id', '') is not null then v_keep := v_keep || (v_items->i->>'id')::uuid; end if;
  end loop;
  delete from public.event_artists where event_id = p_event and event_date_id is null and id <> all (v_keep);

  for i in 0 .. v_n - 1 loop
    v_row := v_items->i;
    v_name := btrim(coalesce(v_row->>'name', ''));
    if v_name = '' then raise exception 'Informe o nome de todos os artistas.'; end if;
    insert into public.artists (name) values (v_name) on conflict (lower(btrim(name))) do nothing;
    select id into v_artist from public.artists where lower(btrim(name)) = lower(v_name);
    v_pt := coalesce(v_row->>'type', 'ARTIST')::public.participation_type;
    v_id := nullif(v_row->>'id', '')::uuid;
    if v_id is not null then
      update public.event_artists set artist_id = v_artist, participation_type = v_pt, sort_order = i
       where id = v_id and event_id = p_event and event_date_id is null;
      if not found then raise exception 'Atração não encontrada.'; end if;
    else
      insert into public.event_artists (event_id, event_date_id, artist_id, participation_type, sort_order)
      values (p_event, null, v_artist, v_pt, i);
    end if;
  end loop;
end $function$
;
CREATE OR REPLACE FUNCTION public.save_event_day(p_day_id uuid, p_lot integer, p_status sale_status, p_types jsonb, p_artists jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_event   uuid;
  v_dup     text;
  r         record;
  v_id      uuid;
  v_artist  uuid;
  v_keep    uuid[];
  v_name    text;
  v_price   numeric;
  v_type    public.participation_type;
  v_cat     public.ticket_category;
  v_qty     int;
begin
  -- permissão
  if not public.is_admin() then
    raise exception 'Sem permissão para salvar este dia.'
      using errcode = '42501';
  end if;

  -- dia existe?
  select event_id into v_event from public.event_dates where id = p_day_id;
  if v_event is null then
    raise exception 'Dia não encontrado (id %).', p_day_id
      using errcode = 'P0002';
  end if;

  -- lote válido
  if p_lot is not null and p_lot < 1 then
    raise exception 'Lote inválido: deve ser 1 ou maior (recebido %).', p_lot
      using errcode = '22023';
  end if;

  -- -------------------------------------------------------------------
  -- VALIDAÇÃO PRÉVIA DOS INGRESSOS (antes de qualquer escrita)
  -- -------------------------------------------------------------------
  select lower(btrim(t->>'name')) into v_dup
    from jsonb_array_elements(coalesce(p_types, '[]'::jsonb)) t
   where btrim(coalesce(t->>'name', '')) <> ''
   group by 1
  having count(*) > 1
   limit 1;

  if v_dup is not null then
    raise exception 'Nome de ingresso repetido no mesmo dia: "%".', v_dup
      using errcode = '23505';
  end if;

  for r in
    select x.t, x.ord
      from jsonb_array_elements(coalesce(p_types, '[]'::jsonb)) with ordinality as x(t, ord)
  loop
    v_name := btrim(coalesce(r.t->>'name', ''));
    if v_name = '' then
      raise exception 'Informe o nome de todos os tipos de ingresso.'
        using errcode = '22023';
    end if;

    begin
      v_price := nullif(btrim(coalesce(r.t->>'price', '')), '')::numeric;
    exception when others then
      raise exception 'Preço inválido no ingresso "%": valor "%". Use 400,00 ou 400.00.',
        v_name, r.t->>'price'
        using errcode = '22023';
    end;

    if v_price is not null and v_price < 0 then
      raise exception 'Preço inválido no ingresso "%": não pode ser negativo.', v_name
        using errcode = '22023';
    end if;
  end loop;

  -- -------------------------------------------------------------------
  -- VALIDAÇÃO PRÉVIA DAS ATRAÇÕES
  -- -------------------------------------------------------------------
  for r in
    select x.t, x.ord
      from jsonb_array_elements(coalesce(p_artists, '[]'::jsonb)) with ordinality as x(t, ord)
  loop
    v_name := btrim(coalesce(r.t->>'name', ''));
    if v_name = '' then
      raise exception 'Informe o nome de todos os artistas.'
        using errcode = '22023';
    end if;
  end loop;

  -- -------------------------------------------------------------------
  -- ESCRITA: cabeçalho do dia
  -- -------------------------------------------------------------------
  update public.event_dates
     set current_lot = p_lot,
         status      = p_status
   where id = p_day_id;

  -- -------------------------------------------------------------------
  -- ESCRITA: tipos de ingresso e preços
  -- -------------------------------------------------------------------
  select coalesce(array_agg((t->>'id')::uuid), '{}'::uuid[])
    into v_keep
    from jsonb_array_elements(coalesce(p_types, '[]'::jsonb)) t
   where nullif(btrim(coalesce(t->>'id', '')), '') is not null;

  delete from public.ticket_types
   where event_date_id = p_day_id
     and area_id is null
     and id <> all (v_keep);

  for r in
    select x.t, x.ord
      from jsonb_array_elements(coalesce(p_types, '[]'::jsonb)) with ordinality as x(t, ord)
  loop
    v_name := btrim(coalesce(r.t->>'name', ''));
    v_price := nullif(btrim(coalesce(r.t->>'price', '')), '')::numeric;

    -- categoria com fallback seguro
    begin
      v_cat := coalesce(nullif(btrim(coalesce(r.t->>'category', '')), ''), 'CUSTOM')::public.ticket_category;
    exception when others then
      v_cat := 'CUSTOM'::public.ticket_category;
    end;

    -- quantidade com fallback seguro
    begin
      v_qty := coalesce(nullif(btrim(coalesce(r.t->>'quantity', '')), '')::int, 1);
    exception when others then
      v_qty := 1;
    end;
    if v_qty < 1 then v_qty := 1; end if;

    v_id := nullif(btrim(coalesce(r.t->>'id', '')), '')::uuid;

    if v_id is not null then
      update public.ticket_types
         set name                  = v_name,
             category              = v_cat,
             quantity_per_purchase = v_qty,
             sort_order            = (r.ord - 1)::int
       where id = v_id
         and event_date_id = p_day_id
         and area_id is null;

      if not found then
        raise exception 'Tipo de ingresso não encontrado neste dia (id %).', v_id
          using errcode = 'P0002';
      end if;
    else
      insert into public.ticket_types
        (event_id, event_date_id, name, category, quantity_per_purchase, sort_order)
      values
        (v_event, p_day_id, v_name, v_cat, v_qty, (r.ord - 1)::int)
      returning id into v_id;
    end if;

    -- preço
    if v_price is null then
      delete from public.ticket_prices where ticket_type_id = v_id;
    else
      update public.ticket_prices
         set amount = round(v_price, 2)
       where ticket_type_id = v_id
         and active;

      if not found then
        insert into public.ticket_prices (ticket_type_id, amount)
        values (v_id, round(v_price, 2));
      end if;
    end if;
  end loop;

  -- -------------------------------------------------------------------
  -- ESCRITA: atrações e participações especiais
  -- -------------------------------------------------------------------
  select coalesce(array_agg((a->>'id')::uuid), '{}'::uuid[])
    into v_keep
    from jsonb_array_elements(coalesce(p_artists, '[]'::jsonb)) a
   where nullif(btrim(coalesce(a->>'id', '')), '') is not null;

  delete from public.event_artists
   where event_date_id = p_day_id
     and id <> all (v_keep);

  for r in
    select x.t, x.ord
      from jsonb_array_elements(coalesce(p_artists, '[]'::jsonb)) with ordinality as x(t, ord)
  loop
    v_name := btrim(coalesce(r.t->>'name', ''));

    -- reaproveita artista existente sem depender de ON CONFLICT
    select id into v_artist
      from public.artists
     where lower(btrim(name)) = lower(v_name)
     limit 1;

    if v_artist is null then
      insert into public.artists (name)
      values (v_name)
      returning id into v_artist;
    end if;

    -- tipo de participação com fallback seguro
    begin
      v_type := coalesce(nullif(btrim(coalesce(r.t->>'type', '')), ''), 'ARTIST')::public.participation_type;
    exception when others then
      v_type := 'ARTIST'::public.participation_type;
    end;

    v_id := nullif(btrim(coalesce(r.t->>'id', '')), '')::uuid;

    if v_id is not null then
      update public.event_artists
         set artist_id          = v_artist,
             participation_type = v_type,
             sort_order         = (r.ord - 1)::int
       where id = v_id
         and event_date_id = p_day_id;

      if not found then
        raise exception 'Atração não encontrada neste dia (id %).', v_id
          using errcode = 'P0002';
      end if;
    else
      insert into public.event_artists
        (event_id, event_date_id, artist_id, participation_type, sort_order)
      values
        (v_event, p_day_id, v_artist, v_type, (r.ord - 1)::int);
    end if;
  end loop;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.save_packages(p_event uuid, p_packages jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
declare
  v_type public.event_type; v_items jsonb; v_n int; i int; j int; v_row jsonb; v_keep uuid[]; v_id uuid;
  v_name text; v_price numeric; v_ids jsonb; v_prices jsonb; v_pn text; v_amount text;
begin
  if not public.is_admin() then raise exception 'Sem permissão.'; end if;
  select type into v_type from public.events where id = p_event;
  if v_type is null then raise exception 'Evento não encontrado.'; end if;
  if v_type = 'EVENTO_EXTERNO' then raise exception 'Pacotes não se aplicam a eventos externos.'; end if;

  v_items := case when jsonb_typeof(p_packages) = 'array' then p_packages else '[]'::jsonb end;
  v_n := jsonb_array_length(v_items);
  v_keep := '{}'::uuid[];
  for i in 0 .. v_n - 1 loop
    if nullif(v_items->i->>'id', '') is not null then v_keep := v_keep || (v_items->i->>'id')::uuid; end if;
  end loop;
  delete from public.packages where event_id = p_event and id <> all (v_keep);

  for i in 0 .. v_n - 1 loop
    v_row := v_items->i;
    v_name := btrim(coalesce(v_row->>'name', ''));
    if v_name = '' then raise exception 'Informe o nome de todos os pacotes.'; end if;
    v_price := null;
    if v_type = 'PRE_CAJU_BLOCOS' then v_price := nullif(v_row->>'price', '')::numeric; end if;
    if v_price is not null and v_price < 0 then raise exception 'Preço inválido.'; end if;
    v_id := nullif(v_row->>'id', '')::uuid;
    if v_id is not null then
      update public.packages
         set name = v_name, status = coalesce(v_row->>'status', 'ON_SALE')::public.sale_status,
             price = round(v_price, 2), sort_order = i
       where id = v_id and event_id = p_event;
      if not found then raise exception 'Pacote não encontrado.'; end if;
    else
      insert into public.packages (event_id, name, status, price, sort_order)
      values (p_event, v_name, coalesce(v_row->>'status', 'ON_SALE')::public.sale_status, round(v_price, 2), i)
      returning id into v_id;
    end if;

    delete from public.package_dates where package_id = v_id;
    delete from public.package_blocks where package_id = v_id;
    delete from public.package_prices where package_id = v_id;

    if v_type = 'PRE_CAJU_BLOCOS' then
      v_ids := case when jsonb_typeof(v_row->'block_ids') = 'array' then v_row->'block_ids' else '[]'::jsonb end;
      if jsonb_array_length(v_ids) = 0 then
        raise exception using message = 'Escolha pelo menos um bloco para o pacote ' || v_name || '.';
      end if;
      for j in 0 .. jsonb_array_length(v_ids) - 1 loop
        insert into public.package_blocks (package_id, block_id) values (v_id, (v_ids->>j)::uuid);
      end loop;
    else
      v_ids := case when jsonb_typeof(v_row->'date_ids') = 'array' then v_row->'date_ids' else '[]'::jsonb end;
      if jsonb_array_length(v_ids) = 0 then
        raise exception using message = 'Escolha pelo menos um dia para o pacote ' || v_name || '.';
      end if;
      for j in 0 .. jsonb_array_length(v_ids) - 1 loop
        insert into public.package_dates (package_id, event_date_id) values (v_id, (v_ids->>j)::uuid);
      end loop;
      v_prices := case when jsonb_typeof(v_row->'prices') = 'array' then v_row->'prices' else '[]'::jsonb end;
      for j in 0 .. jsonb_array_length(v_prices) - 1 loop
        v_pn := btrim(coalesce(v_prices->j->>'name', ''));
        if v_pn = '' then raise exception 'Informe o nome de todos os ingressos do pacote.'; end if;
        v_amount := nullif(v_prices->j->>'amount', '');
        if v_amount is not null then
          insert into public.package_prices (package_id, name, category, amount, sort_order)
          values (v_id, v_pn, coalesce(v_prices->j->>'category', 'CUSTOM')::public.ticket_category,
                  round(v_amount::numeric, 2), j);
        end if;
      end loop;
    end if;
  end loop;
end $function$
;
CREATE OR REPLACE FUNCTION public.save_payment_conditions(p_event uuid, p_items jsonb)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
declare
  v_items jsonb; v_n int; i int; v_row jsonb; v_keep uuid[]; v_id uuid; v_name text; v_method text;
  v_cash boolean; v_max int; v_sur boolean; v_stext text; v_scope public.payment_scope; v_sid uuid; v_group text; v_active boolean;
begin
  if not public.is_admin() then raise exception 'Sem permissão.'; end if;
  if not exists (select 1 from public.events where id = p_event) then raise exception 'Evento não encontrado.'; end if;

  v_items := case when jsonb_typeof(p_items) = 'array' then p_items else '[]'::jsonb end;
  v_n := jsonb_array_length(v_items);
  v_keep := '{}'::uuid[];
  for i in 0 .. v_n - 1 loop
    if nullif(v_items->i->>'id', '') is not null then v_keep := v_keep || (v_items->i->>'id')::uuid; end if;
  end loop;
  delete from public.payment_conditions where event_id = p_event and id <> all (v_keep);

  for i in 0 .. v_n - 1 loop
    v_row := v_items->i;
    v_name := btrim(coalesce(v_row->>'name', ''));
    if v_name = '' then raise exception 'Informe o nome de todas as condições de pagamento.'; end if;
    v_method := coalesce(nullif(v_row->>'method', ''), 'CARTAO');
    v_cash := coalesce((v_row->>'cash_only')::boolean, false) or v_method in ('PIX', 'DINHEIRO');
    v_max := case when v_cash then null else nullif(v_row->>'max_installments', '')::int end;
    if not v_cash and (v_max is null or v_max < 1 or v_max > 24) then
      raise exception using message = 'As parcelas de ' || v_name || ' devem ficar entre 1 e 24.';
    end if;
    v_sur := (not v_cash) and coalesce((v_row->>'has_surcharge')::boolean, false);
    v_stext := case when v_sur then nullif(btrim(coalesce(v_row->>'surcharge_text', '')), '') end;
    if v_sur and v_stext is null then
      raise exception using message = 'Informe o texto do acréscimo de ' || v_name || '.';
    end if;
    v_scope := coalesce(nullif(v_row->>'scope_type', ''), 'EVENT')::public.payment_scope;
    v_sid := case when v_scope = 'EVENT' then null else nullif(v_row->>'scope_id', '')::uuid end;
    v_group := nullif(btrim(coalesce(v_row->>'card_group', '')), '');
    v_active := coalesce((v_row->>'active')::boolean, true);
    v_id := nullif(v_row->>'id', '')::uuid;
    if v_id is not null then
      update public.payment_conditions
         set name = v_name, payment_method = v_method, card_group = v_group, max_installments = v_max, cash_only = v_cash,
             has_surcharge = v_sur, surcharge_text = v_stext, active = v_active, scope_type = v_scope, scope_id = v_sid, sort_order = i
       where id = v_id and event_id = p_event;
      if not found then raise exception 'Condição de pagamento não encontrada.'; end if;
    else
      insert into public.payment_conditions (event_id, scope_type, scope_id, name, payment_method, card_group, max_installments,
                                             cash_only, has_surcharge, surcharge_text, active, sort_order)
      values (p_event, v_scope, v_sid, v_name, v_method, v_group, v_max, v_cash, v_sur, v_stext, v_active, i);
    end if;
  end loop;
end $function$
;
CREATE OR REPLACE FUNCTION public.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$ begin new.updated_at := now(); return new; end $function$
;
CREATE OR REPLACE FUNCTION public.snapshot_diff_summary(p_old jsonb, p_new jsonb)
 RETURNS text
 LANGUAGE plpgsql
 IMMUTABLE
AS $function$
declare parts text[] := '{}';
begin
  if (p_old->'event') - 'status' - 'artwork_path' - 'send_artwork_whatsapp' - 'shown_name' is distinct from
     (p_new->'event') - 'status' - 'artwork_path' - 'send_artwork_whatsapp' - 'shown_name' then parts := array_append(parts, 'Informações do evento'::text); end if;
  if p_old#>'{event,status}' is distinct from p_new#>'{event,status}' then parts := array_append(parts, 'Status'::text); end if;
  if p_old#>'{event,artwork_path}' is distinct from p_new#>'{event,artwork_path}'
     or p_old#>'{event,send_artwork_whatsapp}' is distinct from p_new#>'{event,send_artwork_whatsapp}' then parts := array_append(parts, 'Arte'::text); end if;
  if public._snap_strip(p_old->'dates', array['current_lot']) is distinct from public._snap_strip(p_new->'dates', array['current_lot']) then parts := array_append(parts, 'Datas'::text); end if;
  if public._snap_lots(p_old->'dates') is distinct from public._snap_lots(p_new->'dates')
     or public._snap_lots(p_old->'areas') is distinct from public._snap_lots(p_new->'areas')
     or public._snap_lots(p_old->'blocks') is distinct from public._snap_lots(p_new->'blocks') then parts := array_append(parts, 'Lotes'::text); end if;
  if public._snap_strip(p_old->'areas', array['current_lot']) is distinct from public._snap_strip(p_new->'areas', array['current_lot']) then parts := array_append(parts, 'Áreas'::text); end if;
  if p_old->'ticket_types' is distinct from p_new->'ticket_types' then parts := array_append(parts, 'Ingressos e preços'::text); end if;
  if p_old->'artists' is distinct from p_new->'artists' then parts := array_append(parts, 'Artistas e participações'::text); end if;
  if public._snap_strip(p_old->'blocks', array['current_lot']) is distinct from public._snap_strip(p_new->'blocks', array['current_lot']) then parts := array_append(parts, 'Blocos'::text); end if;
  if p_old->'packages' is distinct from p_new->'packages' then parts := array_append(parts, 'Pacotes'::text); end if;
  if p_old->'payments' is distinct from p_new->'payments' then parts := array_append(parts, 'Formas de pagamento'::text); end if;
  if array_length(parts, 1) is null then return 'Outras alterações'; end if;
  return 'Alterado: ' || array_to_string(parts, ', ');
end $function$
;
CREATE OR REPLACE FUNCTION public.stamp_settings_user()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$ begin new.updated_by := coalesce(auth.uid(), new.updated_by); return new; end $function$
;
CREATE OR REPLACE FUNCTION public.stamp_user()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if tg_op = 'INSERT' then new.created_by := coalesce(new.created_by, auth.uid()); end if;
  new.updated_by := coalesce(auth.uid(), new.updated_by);
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.validate_area()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if (select type from events where id = new.event_id) <> 'EVENTO_EXTERNO' then
    raise exception 'Áreas só são permitidas em Evento Externo.';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.validate_block()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if (select type from events where id = new.event_id) <> 'PRE_CAJU_BLOCOS' then
    raise exception 'Blocos só são permitidos em eventos Pré-Caju Blocos.';
  end if;
  if not exists (select 1 from event_dates where id = new.event_date_id and event_id = new.event_id) then
    raise exception 'O dia não pertence a este evento.';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.validate_event_artist()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if new.event_date_id is not null and not exists (select 1 from event_dates where id = new.event_date_id and event_id = new.event_id) then
    raise exception 'O dia não pertence a este evento.';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.validate_package()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if new.price is not null and (select type from events where id = new.event_id) <> 'PRE_CAJU_BLOCOS' then
    raise exception 'Preço único de pacote só vale para Blocos; use os preços por tipo de ingresso.';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.validate_package_block()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not exists (select 1 from packages p join blocks b on b.event_id = p.event_id
                 where p.id = new.package_id and b.id = new.block_id) then
    raise exception 'O bloco não pertence ao evento do pacote.';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.validate_package_date()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if not exists (select 1 from packages p join event_dates d on d.event_id = p.event_id
                 where p.id = new.package_id and d.id = new.event_date_id) then
    raise exception 'O dia não pertence ao evento do pacote.';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.validate_package_price()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if (select e.type from packages p join events e on e.id = p.event_id where p.id = new.package_id) = 'PRE_CAJU_BLOCOS' then
    raise exception 'Pacote de Blocos usa preço único, não tipos de ingresso.';
  end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.validate_payment_scope()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare ok boolean;
begin
  if new.scope_type = 'EVENT' then return new; end if;
  ok := case new.scope_type
    when 'AREA'    then exists (select 1 from event_areas where id = new.scope_id and event_id = new.event_id)
    when 'DATE'    then exists (select 1 from event_dates where id = new.scope_id and event_id = new.event_id)
    when 'PACKAGE' then exists (select 1 from packages    where id = new.scope_id and event_id = new.event_id)
  end;
  if not coalesce(ok, false) then raise exception 'O escopo do pagamento não pertence a este evento.'; end if;
  return new;
end $function$
;
CREATE OR REPLACE FUNCTION public.validate_ticket_type()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if (select type from events where id = new.event_id) = 'PRE_CAJU_BLOCOS' then
    raise exception 'Blocos têm preço único: não use tipos de ingresso.';
  end if;
  if new.area_id is not null and not exists (select 1 from event_areas where id = new.area_id and event_id = new.event_id) then
    raise exception 'A área não pertence a este evento.';
  end if;
  if new.event_date_id is not null and not exists (select 1 from event_dates where id = new.event_date_id and event_id = new.event_id) then
    raise exception 'O dia não pertence a este evento.';
  end if;
  return new;
end $function$
;

-- GATILHOS

CREATE TRIGGER trg_artists_updated_at BEFORE UPDATE ON public.artists FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_audit_immutable BEFORE DELETE OR UPDATE ON public.audit_log FOR EACH ROW EXECUTE FUNCTION audit_log_immutable();
CREATE TRIGGER trg_blocks_updated_at BEFORE UPDATE ON public.blocks FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_blocks_validate BEFORE INSERT OR UPDATE ON public.blocks FOR EACH ROW EXECUTE FUNCTION validate_block();
CREATE TRIGGER trg_bot_settings_stamp BEFORE INSERT OR UPDATE ON public.bot_settings FOR EACH ROW EXECUTE FUNCTION stamp_settings_user();
CREATE TRIGGER trg_bot_settings_updated_at BEFORE UPDATE ON public.bot_settings FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_event_areas_pay_cleanup AFTER DELETE ON public.event_areas FOR EACH ROW EXECUTE FUNCTION cleanup_payment_scope();
CREATE TRIGGER trg_event_areas_updated_at BEFORE UPDATE ON public.event_areas FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_event_areas_validate BEFORE INSERT OR UPDATE ON public.event_areas FOR EACH ROW EXECUTE FUNCTION validate_area();
CREATE TRIGGER trg_event_artists_validate BEFORE INSERT OR UPDATE ON public.event_artists FOR EACH ROW EXECUTE FUNCTION validate_event_artist();
CREATE TRIGGER trg_event_dates_pay_cleanup AFTER DELETE ON public.event_dates FOR EACH ROW EXECUTE FUNCTION cleanup_payment_scope();
CREATE TRIGGER trg_event_dates_updated_at BEFORE UPDATE ON public.event_dates FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_event_versions_immutable BEFORE DELETE OR UPDATE ON public.event_versions FOR EACH ROW EXECUTE FUNCTION event_versions_immutable();
CREATE TRIGGER trg_events_stamp BEFORE INSERT OR UPDATE ON public.events FOR EACH ROW EXECUTE FUNCTION stamp_user();
CREATE TRIGGER trg_events_type_immutable BEFORE UPDATE ON public.events FOR EACH ROW EXECUTE FUNCTION events_type_immutable();
CREATE TRIGGER trg_events_updated_at BEFORE UPDATE ON public.events FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_package_blocks_validate BEFORE INSERT OR UPDATE ON public.package_blocks FOR EACH ROW EXECUTE FUNCTION validate_package_block();
CREATE TRIGGER trg_package_dates_validate BEFORE INSERT OR UPDATE ON public.package_dates FOR EACH ROW EXECUTE FUNCTION validate_package_date();
CREATE TRIGGER trg_package_prices_validate BEFORE INSERT OR UPDATE ON public.package_prices FOR EACH ROW EXECUTE FUNCTION validate_package_price();
CREATE TRIGGER trg_packages_pay_cleanup AFTER DELETE ON public.packages FOR EACH ROW EXECUTE FUNCTION cleanup_payment_scope();
CREATE TRIGGER trg_packages_updated_at BEFORE UPDATE ON public.packages FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_packages_validate BEFORE INSERT OR UPDATE ON public.packages FOR EACH ROW EXECUTE FUNCTION validate_package();
CREATE TRIGGER trg_payment_conditions_updated_at BEFORE UPDATE ON public.payment_conditions FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_payment_conditions_validate BEFORE INSERT OR UPDATE ON public.payment_conditions FOR EACH ROW EXECUTE FUNCTION validate_payment_scope();
CREATE TRIGGER trg_profiles_updated_at BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_publications_immutable BEFORE DELETE OR UPDATE ON public.publications FOR EACH ROW EXECUTE FUNCTION publications_immutable();
CREATE TRIGGER trg_ticket_prices_updated_at BEFORE UPDATE ON public.ticket_prices FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_ticket_types_updated_at BEFORE UPDATE ON public.ticket_types FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_ticket_types_validate BEFORE INSERT OR UPDATE ON public.ticket_types FOR EACH ROW EXECUTE FUNCTION validate_ticket_type();

-- RLS LIGADO

ALTER TABLE public.artists ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.blocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bot_publication ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bot_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bot_status ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_areas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_artists ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_dates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_versions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.package_blocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.package_dates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.package_prices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.packages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_conditions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.publications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ticket_prices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ticket_types ENABLE ROW LEVEL SECURITY;

-- POLITICAS (public e storage)

CREATE POLICY artists_admin_delete ON public.artists AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY artists_admin_insert ON public.artists AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY artists_admin_select ON public.artists AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY artists_admin_update ON public.artists AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY audit_master_select ON public.audit_log AS PERMISSIVE FOR SELECT TO authenticated USING (is_master());
CREATE POLICY blocks_admin_delete ON public.blocks AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY blocks_admin_insert ON public.blocks AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY blocks_admin_select ON public.blocks AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY blocks_admin_update ON public.blocks AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY bot_settings_admin_select ON public.bot_settings AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY bot_settings_master_delete ON public.bot_settings AS PERMISSIVE FOR DELETE TO authenticated USING (is_master());
CREATE POLICY bot_settings_master_insert ON public.bot_settings AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_master());
CREATE POLICY bot_settings_master_update ON public.bot_settings AS PERMISSIVE FOR UPDATE TO authenticated USING (is_master()) WITH CHECK (is_master());
CREATE POLICY event_areas_admin_delete ON public.event_areas AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY event_areas_admin_insert ON public.event_areas AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY event_areas_admin_select ON public.event_areas AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY event_areas_admin_update ON public.event_areas AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY event_artists_admin_delete ON public.event_artists AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY event_artists_admin_insert ON public.event_artists AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY event_artists_admin_select ON public.event_artists AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY event_artists_admin_update ON public.event_artists AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY event_dates_admin_delete ON public.event_dates AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY event_dates_admin_insert ON public.event_dates AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY event_dates_admin_select ON public.event_dates AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY event_dates_admin_update ON public.event_dates AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY event_versions_admin_select ON public.event_versions AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY events_admin_insert ON public.events AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY events_admin_select ON public.events AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY events_admin_update ON public.events AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY events_master_delete ON public.events AS PERMISSIVE FOR DELETE TO authenticated USING (is_master());
CREATE POLICY package_blocks_admin_delete ON public.package_blocks AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY package_blocks_admin_insert ON public.package_blocks AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY package_blocks_admin_select ON public.package_blocks AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY package_blocks_admin_update ON public.package_blocks AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY package_dates_admin_delete ON public.package_dates AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY package_dates_admin_insert ON public.package_dates AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY package_dates_admin_select ON public.package_dates AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY package_dates_admin_update ON public.package_dates AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY package_prices_admin_delete ON public.package_prices AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY package_prices_admin_insert ON public.package_prices AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY package_prices_admin_select ON public.package_prices AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY package_prices_admin_update ON public.package_prices AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY packages_admin_delete ON public.packages AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY packages_admin_insert ON public.packages AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY packages_admin_select ON public.packages AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY packages_admin_update ON public.packages AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY payment_conditions_admin_delete ON public.payment_conditions AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY payment_conditions_admin_insert ON public.payment_conditions AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY payment_conditions_admin_select ON public.payment_conditions AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY payment_conditions_admin_update ON public.payment_conditions AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY profiles_select_master ON public.profiles AS PERMISSIVE FOR SELECT TO authenticated USING (is_master());
CREATE POLICY profiles_select_own ON public.profiles AS PERMISSIVE FOR SELECT TO authenticated USING ((user_id = auth.uid()));
CREATE POLICY ticket_prices_admin_delete ON public.ticket_prices AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY ticket_prices_admin_insert ON public.ticket_prices AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY ticket_prices_admin_select ON public.ticket_prices AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY ticket_prices_admin_update ON public.ticket_prices AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY ticket_types_admin_delete ON public.ticket_types AS PERMISSIVE FOR DELETE TO authenticated USING (is_admin());
CREATE POLICY ticket_types_admin_insert ON public.ticket_types AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (is_admin());
CREATE POLICY ticket_types_admin_select ON public.ticket_types AS PERMISSIVE FOR SELECT TO authenticated USING (is_admin());
CREATE POLICY ticket_types_admin_update ON public.ticket_types AS PERMISSIVE FOR UPDATE TO authenticated USING (is_admin()) WITH CHECK (is_admin());
CREATE POLICY event_artworks_admin_delete ON storage.objects AS PERMISSIVE FOR DELETE TO authenticated USING (((bucket_id = 'event-artworks'::text) AND is_admin()));
CREATE POLICY event_artworks_admin_insert ON storage.objects AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((bucket_id = 'event-artworks'::text) AND is_admin()));
CREATE POLICY event_artworks_admin_select ON storage.objects AS PERMISSIVE FOR SELECT TO authenticated USING (((bucket_id = 'event-artworks'::text) AND is_admin()));
CREATE POLICY event_artworks_admin_update ON storage.objects AS PERMISSIVE FOR UPDATE TO authenticated USING (((bucket_id = 'event-artworks'::text) AND is_admin())) WITH CHECK (((bucket_id = 'event-artworks'::text) AND is_admin()));

-- PERMISSOES DAS FUNCOES (como estao hoje: primeiro tira tudo, depois devolve o que existe no projeto)

REVOKE ALL ON FUNCTION _bot_names(jsonb,date,text,text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION _bot_pay(jsonb,text,text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION _bot_ts(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION _bot_types(jsonb,text,text,boolean) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION _create_event_version(uuid,jsonb,text,text,uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION _snap_lots(jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION _snap_strip(jsonb,text[]) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION app_today() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION audit_log_immutable() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION bot_api_meta(date) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION bot_api_payload(date,text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION bot_build_payload(jsonb,integer,timestamp with time zone,date,text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION bot_event_view(jsonb,date,text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION bot_preview_payload(date,text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION bot_publish_status() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION bot_report_status(jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION build_event_snapshot(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION can_publish_now() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION cleanup_payment_scope() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION commit_event_version(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION compile_bot_content() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION copy_day_setup(uuid,uuid[]) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION debug_save_event_day(uuid,integer,sale_status,jsonb,jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION event_is_eligible(uuid,date) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION event_next_valid_date(uuid,date) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION event_versions_immutable() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION events_type_immutable() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION get_bot_qr() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION get_bot_status() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION is_admin() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION is_master() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION log_audit(text,text,text,jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION package_is_eligible(uuid,date) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION payment_condition_label(boolean,integer,boolean) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION publications_immutable() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION publish_to_bot() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION restore_event_version(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION rls_auto_enable() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION save_bot_setting(text,jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION save_day_blocks(uuid,jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION save_event_areas(uuid,jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION save_event_artists(uuid,jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION save_event_day(uuid,integer,sale_status,jsonb,jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION save_packages(uuid,jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION save_payment_conditions(uuid,jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION set_updated_at() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION snapshot_diff_summary(jsonb,jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION stamp_settings_user() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION stamp_user() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION validate_area() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION validate_block() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION validate_event_artist() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION validate_package() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION validate_package_block() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION validate_package_date() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION validate_package_price() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION validate_payment_scope() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION validate_ticket_type() FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION _bot_names(jsonb,date,text,text) TO service_role;
GRANT EXECUTE ON FUNCTION _bot_pay(jsonb,text,text) TO service_role;
GRANT EXECUTE ON FUNCTION _bot_ts(text) TO service_role;
GRANT EXECUTE ON FUNCTION _bot_types(jsonb,text,text,boolean) TO service_role;
GRANT EXECUTE ON FUNCTION _create_event_version(uuid,jsonb,text,text,uuid) TO service_role;
GRANT EXECUTE ON FUNCTION _snap_lots(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION _snap_strip(jsonb,text[]) TO service_role;
GRANT EXECUTE ON FUNCTION app_today() TO authenticated;
GRANT EXECUTE ON FUNCTION app_today() TO service_role;
GRANT EXECUTE ON FUNCTION audit_log_immutable() TO PUBLIC;
GRANT EXECUTE ON FUNCTION audit_log_immutable() TO anon;
GRANT EXECUTE ON FUNCTION audit_log_immutable() TO authenticated;
GRANT EXECUTE ON FUNCTION audit_log_immutable() TO service_role;
GRANT EXECUTE ON FUNCTION bot_api_meta(date) TO service_role;
GRANT EXECUTE ON FUNCTION bot_api_payload(date,text) TO service_role;
GRANT EXECUTE ON FUNCTION bot_build_payload(jsonb,integer,timestamp with time zone,date,text) TO service_role;
GRANT EXECUTE ON FUNCTION bot_event_view(jsonb,date,text) TO service_role;
GRANT EXECUTE ON FUNCTION bot_preview_payload(date,text) TO authenticated;
GRANT EXECUTE ON FUNCTION bot_preview_payload(date,text) TO service_role;
GRANT EXECUTE ON FUNCTION bot_publish_status() TO authenticated;
GRANT EXECUTE ON FUNCTION bot_publish_status() TO service_role;
GRANT EXECUTE ON FUNCTION bot_report_status(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION build_event_snapshot(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION can_publish_now() TO authenticated;
GRANT EXECUTE ON FUNCTION can_publish_now() TO service_role;
GRANT EXECUTE ON FUNCTION cleanup_payment_scope() TO authenticated;
GRANT EXECUTE ON FUNCTION cleanup_payment_scope() TO service_role;
GRANT EXECUTE ON FUNCTION commit_event_version(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION commit_event_version(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION compile_bot_content() TO service_role;
GRANT EXECUTE ON FUNCTION copy_day_setup(uuid,uuid[]) TO authenticated;
GRANT EXECUTE ON FUNCTION copy_day_setup(uuid,uuid[]) TO service_role;
GRANT EXECUTE ON FUNCTION debug_save_event_day(uuid,integer,sale_status,jsonb,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION debug_save_event_day(uuid,integer,sale_status,jsonb,jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION event_is_eligible(uuid,date) TO authenticated;
GRANT EXECUTE ON FUNCTION event_is_eligible(uuid,date) TO service_role;
GRANT EXECUTE ON FUNCTION event_next_valid_date(uuid,date) TO authenticated;
GRANT EXECUTE ON FUNCTION event_next_valid_date(uuid,date) TO service_role;
GRANT EXECUTE ON FUNCTION event_versions_immutable() TO service_role;
GRANT EXECUTE ON FUNCTION events_type_immutable() TO PUBLIC;
GRANT EXECUTE ON FUNCTION events_type_immutable() TO anon;
GRANT EXECUTE ON FUNCTION events_type_immutable() TO authenticated;
GRANT EXECUTE ON FUNCTION events_type_immutable() TO service_role;
GRANT EXECUTE ON FUNCTION get_bot_qr() TO authenticated;
GRANT EXECUTE ON FUNCTION get_bot_qr() TO service_role;
GRANT EXECUTE ON FUNCTION get_bot_status() TO authenticated;
GRANT EXECUTE ON FUNCTION get_bot_status() TO service_role;
GRANT EXECUTE ON FUNCTION is_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION is_admin() TO service_role;
GRANT EXECUTE ON FUNCTION is_master() TO authenticated;
GRANT EXECUTE ON FUNCTION is_master() TO service_role;
GRANT EXECUTE ON FUNCTION log_audit(text,text,text,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION log_audit(text,text,text,jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION package_is_eligible(uuid,date) TO authenticated;
GRANT EXECUTE ON FUNCTION package_is_eligible(uuid,date) TO service_role;
GRANT EXECUTE ON FUNCTION payment_condition_label(boolean,integer,boolean) TO PUBLIC;
GRANT EXECUTE ON FUNCTION payment_condition_label(boolean,integer,boolean) TO anon;
GRANT EXECUTE ON FUNCTION payment_condition_label(boolean,integer,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION payment_condition_label(boolean,integer,boolean) TO service_role;
GRANT EXECUTE ON FUNCTION publications_immutable() TO service_role;
GRANT EXECUTE ON FUNCTION publish_to_bot() TO authenticated;
GRANT EXECUTE ON FUNCTION publish_to_bot() TO service_role;
GRANT EXECUTE ON FUNCTION restore_event_version(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION restore_event_version(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION rls_auto_enable() TO PUBLIC;
GRANT EXECUTE ON FUNCTION rls_auto_enable() TO anon;
GRANT EXECUTE ON FUNCTION rls_auto_enable() TO authenticated;
GRANT EXECUTE ON FUNCTION rls_auto_enable() TO service_role;
GRANT EXECUTE ON FUNCTION save_bot_setting(text,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION save_bot_setting(text,jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION save_day_blocks(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION save_day_blocks(uuid,jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION save_event_areas(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION save_event_areas(uuid,jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION save_event_artists(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION save_event_artists(uuid,jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION save_event_day(uuid,integer,sale_status,jsonb,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION save_event_day(uuid,integer,sale_status,jsonb,jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION save_packages(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION save_packages(uuid,jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION save_payment_conditions(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION save_payment_conditions(uuid,jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION set_updated_at() TO PUBLIC;
GRANT EXECUTE ON FUNCTION set_updated_at() TO anon;
GRANT EXECUTE ON FUNCTION set_updated_at() TO authenticated;
GRANT EXECUTE ON FUNCTION set_updated_at() TO service_role;
GRANT EXECUTE ON FUNCTION snapshot_diff_summary(jsonb,jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION stamp_settings_user() TO PUBLIC;
GRANT EXECUTE ON FUNCTION stamp_settings_user() TO anon;
GRANT EXECUTE ON FUNCTION stamp_settings_user() TO authenticated;
GRANT EXECUTE ON FUNCTION stamp_settings_user() TO service_role;
GRANT EXECUTE ON FUNCTION stamp_user() TO PUBLIC;
GRANT EXECUTE ON FUNCTION stamp_user() TO anon;
GRANT EXECUTE ON FUNCTION stamp_user() TO authenticated;
GRANT EXECUTE ON FUNCTION stamp_user() TO service_role;
GRANT EXECUTE ON FUNCTION validate_area() TO PUBLIC;
GRANT EXECUTE ON FUNCTION validate_area() TO anon;
GRANT EXECUTE ON FUNCTION validate_area() TO authenticated;
GRANT EXECUTE ON FUNCTION validate_area() TO service_role;
GRANT EXECUTE ON FUNCTION validate_block() TO PUBLIC;
GRANT EXECUTE ON FUNCTION validate_block() TO anon;
GRANT EXECUTE ON FUNCTION validate_block() TO authenticated;
GRANT EXECUTE ON FUNCTION validate_block() TO service_role;
GRANT EXECUTE ON FUNCTION validate_event_artist() TO PUBLIC;
GRANT EXECUTE ON FUNCTION validate_event_artist() TO anon;
GRANT EXECUTE ON FUNCTION validate_event_artist() TO authenticated;
GRANT EXECUTE ON FUNCTION validate_event_artist() TO service_role;
GRANT EXECUTE ON FUNCTION validate_package() TO PUBLIC;
GRANT EXECUTE ON FUNCTION validate_package() TO anon;
GRANT EXECUTE ON FUNCTION validate_package() TO authenticated;
GRANT EXECUTE ON FUNCTION validate_package() TO service_role;
GRANT EXECUTE ON FUNCTION validate_package_block() TO PUBLIC;
GRANT EXECUTE ON FUNCTION validate_package_block() TO anon;
GRANT EXECUTE ON FUNCTION validate_package_block() TO authenticated;
GRANT EXECUTE ON FUNCTION validate_package_block() TO service_role;
GRANT EXECUTE ON FUNCTION validate_package_date() TO PUBLIC;
GRANT EXECUTE ON FUNCTION validate_package_date() TO anon;
GRANT EXECUTE ON FUNCTION validate_package_date() TO authenticated;
GRANT EXECUTE ON FUNCTION validate_package_date() TO service_role;
GRANT EXECUTE ON FUNCTION validate_package_price() TO PUBLIC;
GRANT EXECUTE ON FUNCTION validate_package_price() TO anon;
GRANT EXECUTE ON FUNCTION validate_package_price() TO authenticated;
GRANT EXECUTE ON FUNCTION validate_package_price() TO service_role;
GRANT EXECUTE ON FUNCTION validate_payment_scope() TO PUBLIC;
GRANT EXECUTE ON FUNCTION validate_payment_scope() TO anon;
GRANT EXECUTE ON FUNCTION validate_payment_scope() TO authenticated;
GRANT EXECUTE ON FUNCTION validate_payment_scope() TO service_role;
GRANT EXECUTE ON FUNCTION validate_ticket_type() TO PUBLIC;
GRANT EXECUTE ON FUNCTION validate_ticket_type() TO anon;
GRANT EXECUTE ON FUNCTION validate_ticket_type() TO authenticated;
GRANT EXECUTE ON FUNCTION validate_ticket_type() TO service_role;

-- PERMISSOES DAS TABELAS (como estao hoje; anon nao tem nenhuma tabela)

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.artists TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.artists TO service_role;
GRANT MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE ON public.audit_log TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.audit_log TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.blocks TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.blocks TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.bot_publication TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.bot_settings TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.bot_settings TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.bot_status TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.event_areas TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.event_areas TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.event_artists TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.event_artists TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.event_dates TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.event_dates TO service_role;
GRANT MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE ON public.event_versions TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.event_versions TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.events TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.events TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.events_display TO anon;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.events_display TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.events_display TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.package_blocks TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.package_blocks TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.package_dates TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.package_dates TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.package_prices TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.package_prices TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.packages TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.packages TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.payment_conditions TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.payment_conditions TO service_role;
GRANT MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE ON public.profiles TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.profiles TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.publications TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.ticket_prices TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.ticket_prices TO service_role;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.ticket_types TO authenticated;
GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.ticket_types TO service_role;

-- STORAGE (o bucket; os arquivos das artes NAO estao aqui)

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES ('event-artworks', 'event-artworks', true, 2097152, '{image/jpeg,image/png}'::text[]) ON CONFLICT (id) DO NOTHING;

-- GATILHO DE EVENTO (liga o RLS sozinho em toda tabela nova do public)

CREATE EVENT TRIGGER ensure_rls ON ddl_command_end WHEN TAG IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO') EXECUTE FUNCTION rls_auto_enable();
