create extension if not exists pgcrypto;

create table if not exists public.presenters (
  id text primary key,
  name text not null,
  sort_order integer not null unique,
  active boolean not null default true
);

insert into public.presenters (id, name, sort_order, active) values
  ('project-01', 'Roy yarhi', 1, true),
  ('project-02', 'Victoria Elkind', 2, true),
  ('project-03', 'Yaniv Afingar', 3, true),
  ('project-04', 'Dor Yosef', 4, true),
  ('project-05', 'Elias Khoury', 5, true),
  ('project-06', 'Roshdy Abu Alteef', 6, false),
  ('project-07', 'Alex Roif', 7, true),
  ('project-08', 'Oren Chaldkeas', 8, true),
  ('project-09', 'Yulya Thizevski', 9, false),
  ('project-10', 'Guy Geisler', 10, true),
  ('project-11', 'Roye Yabkovitch', 11, true),
  ('project-12', 'Karam Saadi', 12, true)
on conflict (id) do update
set name = excluded.name,
    sort_order = excluded.sort_order,
    active = excluded.active;

create table if not exists public.votes (
  id uuid primary key default gen_random_uuid(),
  voter_name text not null check (char_length(btrim(voter_name)) between 1 and 80),
  voter_name_key text generated always as (lower(btrim(voter_name))) stored,
  voter_role text not null check (voter_role in ('audience', 'judge')),
  presenter_id text not null references public.presenters(id) on update cascade on delete restrict,
  presenter_name text not null,
  score smallint not null check (score between 1 and 10),
  created_at timestamptz not null default now()
);

create unique index if not exists votes_one_per_voter_role_presenter
  on public.votes (voter_role, voter_name_key, presenter_id);

create unique index if not exists votes_one_high_score_per_voter
  on public.votes (voter_name_key, score)
  where score in (8, 9, 10);

alter table public.presenters enable row level security;
alter table public.votes enable row level security;

revoke all on public.presenters from anon, authenticated;
revoke all on public.votes from anon, authenticated;
