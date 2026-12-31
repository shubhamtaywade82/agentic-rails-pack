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

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: accounts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.accounts (
    id bigint NOT NULL,
    name character varying NOT NULL,
    api_token_digest character varying NOT NULL,
    refund_window_hours integer DEFAULT 24 NOT NULL,
    late_refund_percent integer DEFAULT 0 NOT NULL,
    automatic_refunds boolean DEFAULT false NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    billing_service boolean DEFAULT false NOT NULL,
    CONSTRAINT accounts_late_percent CHECK (((late_refund_percent >= 0) AND (late_refund_percent <= 100))),
    CONSTRAINT accounts_refund_window CHECK ((refund_window_hours >= 0))
);


--
-- Name: accounts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.accounts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: accounts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.accounts_id_seq OWNED BY public.accounts.id;


--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: billing_refunds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.billing_refunds (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    key character varying NOT NULL,
    payment_id character varying NOT NULL,
    amount_cents integer NOT NULL,
    status character varying DEFAULT 'requested'::character varying NOT NULL,
    provider_refund_id character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT billing_refunds_amount CHECK ((amount_cents > 0)),
    CONSTRAINT billing_refunds_receipt CHECK ((((status)::text = 'succeeded'::text) = (provider_refund_id IS NOT NULL))),
    CONSTRAINT billing_refunds_status CHECK (((status)::text = ANY ((ARRAY['requested'::character varying, 'sending'::character varying, 'succeeded'::character varying, 'failed'::character varying, 'paid_by_hand'::character varying])::text[])))
);

ALTER TABLE ONLY public.billing_refunds FORCE ROW LEVEL SECURITY;


--
-- Name: billing_refunds_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.billing_refunds_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: billing_refunds_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.billing_refunds_id_seq OWNED BY public.billing_refunds.id;


--
-- Name: billing_remote_refunds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.billing_remote_refunds (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    key character varying NOT NULL,
    payment_id character varying NOT NULL,
    amount_cents integer NOT NULL,
    status character varying DEFAULT 'requested'::character varying NOT NULL,
    delivered_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT billing_remote_refunds_amount CHECK ((amount_cents > 0))
);

ALTER TABLE ONLY public.billing_remote_refunds FORCE ROW LEVEL SECURITY;


--
-- Name: billing_remote_refunds_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.billing_remote_refunds_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: billing_remote_refunds_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.billing_remote_refunds_id_seq OWNED BY public.billing_remote_refunds.id;


--
-- Name: bookings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bookings (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    room_id bigint NOT NULL,
    starts_at timestamp(6) without time zone NOT NULL,
    price_cents integer NOT NULL,
    currency character varying DEFAULT 'EUR'::character varying NOT NULL,
    status character varying DEFAULT 'confirmed'::character varying NOT NULL,
    payment_id character varying NOT NULL,
    cancelled_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT bookings_cancelled_at CHECK ((((status)::text = 'cancelled'::text) = (cancelled_at IS NOT NULL))),
    CONSTRAINT bookings_price CHECK ((price_cents >= 0)),
    CONSTRAINT bookings_status CHECK (((status)::text = ANY ((ARRAY['confirmed'::character varying, 'cancelled'::character varying])::text[])))
);

ALTER TABLE ONLY public.bookings FORCE ROW LEVEL SECURITY;


--
-- Name: bookings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bookings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bookings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bookings_id_seq OWNED BY public.bookings.id;


--
-- Name: rooms; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rooms (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    name character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.rooms FORCE ROW LEVEL SECURITY;


--
-- Name: rooms_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.rooms_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: rooms_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.rooms_id_seq OWNED BY public.rooms.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: webhooks_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.webhooks_events (
    id bigint NOT NULL,
    provider character varying NOT NULL,
    external_id character varying NOT NULL,
    payload jsonb NOT NULL,
    processed_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: webhooks_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.webhooks_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: webhooks_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.webhooks_events_id_seq OWNED BY public.webhooks_events.id;


--
-- Name: accounts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts ALTER COLUMN id SET DEFAULT nextval('public.accounts_id_seq'::regclass);


--
-- Name: billing_refunds id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_refunds ALTER COLUMN id SET DEFAULT nextval('public.billing_refunds_id_seq'::regclass);


--
-- Name: billing_remote_refunds id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_remote_refunds ALTER COLUMN id SET DEFAULT nextval('public.billing_remote_refunds_id_seq'::regclass);


--
-- Name: bookings id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bookings ALTER COLUMN id SET DEFAULT nextval('public.bookings_id_seq'::regclass);


--
-- Name: rooms id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rooms ALTER COLUMN id SET DEFAULT nextval('public.rooms_id_seq'::regclass);


--
-- Name: webhooks_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhooks_events ALTER COLUMN id SET DEFAULT nextval('public.webhooks_events_id_seq'::regclass);


--
-- Name: accounts accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts
    ADD CONSTRAINT accounts_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: billing_refunds billing_refunds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_refunds
    ADD CONSTRAINT billing_refunds_pkey PRIMARY KEY (id);


--
-- Name: billing_remote_refunds billing_remote_refunds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_remote_refunds
    ADD CONSTRAINT billing_remote_refunds_pkey PRIMARY KEY (id);


--
-- Name: bookings bookings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bookings
    ADD CONSTRAINT bookings_pkey PRIMARY KEY (id);


--
-- Name: rooms rooms_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rooms
    ADD CONSTRAINT rooms_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: webhooks_events webhooks_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhooks_events
    ADD CONSTRAINT webhooks_events_pkey PRIMARY KEY (id);


--
-- Name: index_accounts_on_api_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_accounts_on_api_token_digest ON public.accounts USING btree (api_token_digest);


--
-- Name: index_billing_refunds_on_account_id_and_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_billing_refunds_on_account_id_and_key ON public.billing_refunds USING btree (account_id, key);


--
-- Name: index_billing_refunds_on_account_id_and_status_and_updated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billing_refunds_on_account_id_and_status_and_updated_at ON public.billing_refunds USING btree (account_id, status, updated_at);


--
-- Name: index_billing_remote_refunds_on_account_id_and_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_billing_remote_refunds_on_account_id_and_key ON public.billing_remote_refunds USING btree (account_id, key);


--
-- Name: index_billing_remote_refunds_undelivered; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billing_remote_refunds_undelivered ON public.billing_remote_refunds USING btree (account_id, updated_at) WHERE (delivered_at IS NULL);


--
-- Name: index_bookings_on_account_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_bookings_on_account_id_and_id ON public.bookings USING btree (account_id, id);


--
-- Name: index_bookings_on_account_id_and_room_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bookings_on_account_id_and_room_id ON public.bookings USING btree (account_id, room_id);


--
-- Name: index_rooms_on_account_id_and_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_rooms_on_account_id_and_id ON public.rooms USING btree (account_id, id);


--
-- Name: index_rooms_on_account_id_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_rooms_on_account_id_and_name ON public.rooms USING btree (account_id, name);


--
-- Name: index_webhooks_events_on_provider_and_external_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_webhooks_events_on_provider_and_external_id ON public.webhooks_events USING btree (provider, external_id);


--
-- Name: bookings fk_rails_31130abe16; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bookings
    ADD CONSTRAINT fk_rails_31130abe16 FOREIGN KEY (account_id) REFERENCES public.accounts(id);


--
-- Name: bookings fk_rails_7036c213da; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bookings
    ADD CONSTRAINT fk_rails_7036c213da FOREIGN KEY (account_id, room_id) REFERENCES public.rooms(account_id, id);


--
-- Name: billing_refunds fk_rails_7aa511eb16; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_refunds
    ADD CONSTRAINT fk_rails_7aa511eb16 FOREIGN KEY (account_id) REFERENCES public.accounts(id);


--
-- Name: billing_remote_refunds fk_rails_8434844d1b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_remote_refunds
    ADD CONSTRAINT fk_rails_8434844d1b FOREIGN KEY (account_id) REFERENCES public.accounts(id);


--
-- Name: rooms fk_rails_b87436240e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rooms
    ADD CONSTRAINT fk_rails_b87436240e FOREIGN KEY (account_id) REFERENCES public.accounts(id);


--
-- Name: billing_refunds account_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY account_isolation ON public.billing_refunds USING ((account_id = (NULLIF(current_setting('app.account_id'::text, true), ''::text))::bigint));


--
-- Name: billing_remote_refunds account_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY account_isolation ON public.billing_remote_refunds USING ((account_id = (NULLIF(current_setting('app.account_id'::text, true), ''::text))::bigint));


--
-- Name: bookings account_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY account_isolation ON public.bookings USING ((account_id = (NULLIF(current_setting('app.account_id'::text, true), ''::text))::bigint));


--
-- Name: rooms account_isolation; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY account_isolation ON public.rooms USING ((account_id = (NULLIF(current_setting('app.account_id'::text, true), ''::text))::bigint));


--
-- Name: billing_refunds; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.billing_refunds ENABLE ROW LEVEL SECURITY;

--
-- Name: billing_remote_refunds; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.billing_remote_refunds ENABLE ROW LEVEL SECURITY;

--
-- Name: bookings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.bookings ENABLE ROW LEVEL SECURITY;

--
-- Name: rooms; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.rooms ENABLE ROW LEVEL SECURITY;

--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261230180555'),
('20261230000005'),
('20261230000003'),
('20261230000002'),
('20261230000001');

