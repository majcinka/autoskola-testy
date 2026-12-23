-- Databáza pre webovú appku „Testy B“ (Supabase, PostgreSQL).
-- Každý prihlásený používateľ vidí a mení len svoje riadky (Row Level Security).
-- Spustiť raz v Supabase: SQL Editor -> New query -> vložiť -> Run.

create table if not exists public.znacky (
  user_id  uuid not null default auth.uid() references auth.users on delete cascade,
  kod      text not null,
  stav     text not null check (stav in ('v', 'c', 'n')),   -- viem / čiastočne / neviem
  upraveny timestamptz not null default now(),
  primary key (user_id, kod)
);

create table if not exists public.vysledky (
  user_id   uuid not null default auth.uid() references auth.users on delete cascade,
  variant   int  not null check (variant between 1 and 999),
  pokusy    int  not null default 0,
  najlepsie int  not null default 0,
  posledne  int  not null default 0,
  kedy      text,
  primary key (user_id, variant)
);

create table if not exists public.rozpracovane (
  user_id  uuid not null default auth.uid() references auth.users on delete cascade,
  kluc     text not null,              -- test:v12 alebo test:cv
  data     jsonb not null,
  upraveny timestamptz not null default now(),
  primary key (user_id, kluc)
);

alter table public.znacky       enable row level security;
alter table public.vysledky     enable row level security;
alter table public.rozpracovane enable row level security;

drop policy if exists "vlastne riadky" on public.znacky;
drop policy if exists "vlastne riadky" on public.vysledky;
drop policy if exists "vlastne riadky" on public.rozpracovane;
create policy "vlastne riadky" on public.znacky       for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "vlastne riadky" on public.vysledky     for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "vlastne riadky" on public.rozpracovane for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

grant select, insert, update, delete on public.znacky, public.vysledky, public.rozpracovane to authenticated;

-- Súkromné úložisko s otázkami a obrázkami: čítať môžu len prihlásení.
insert into storage.buckets (id, name, public) values ('data', 'data', false) on conflict (id) do nothing;
drop policy if exists "prihlaseni citaju data" on storage.objects;
create policy "prihlaseni citaju data" on storage.objects for select to authenticated using (bucket_id = 'data');

-- Denný „ping“ z GitHub Actions, aby sa bezplatný projekt neuspal pre nečinnosť. Nevracia žiadne údaje.
create or replace function public.ping() returns timestamptz language sql stable as $$ select now() $$;
revoke all on function public.ping() from public;
grant execute on function public.ping() to anon, authenticated;
