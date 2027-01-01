-- Idol Star optional cloud sync schema (Supabase / Postgres).
-- Run this in the SQL editor of your own Supabase project, then paste the
-- project URL and the anon key into Store -> Community -> Cloud sync.
-- Cloud sync is OFF by default. The game only sends a display name, city,
-- best score, season number, post text and likes. No account, email or
-- device id is sent.

create table if not exists public.idolstar_scores (
  row_id text primary key,
  player_name text not null check (char_length(player_name) <= 40),
  city text not null default '' check (char_length(city) <= 40),
  score integer not null default 0,
  season integer not null default 1,
  created_at timestamptz not null default now()
);

create table if not exists public.idolstar_posts (
  post_id text primary key,
  author text not null check (char_length(author) <= 40),
  city text not null default '' check (char_length(city) <= 40),
  text text not null check (char_length(text) <= 160),
  likes integer not null default 0,
  day integer not null default 1,
  created_at timestamptz not null default now()
);

alter table public.idolstar_scores enable row level security;
alter table public.idolstar_posts enable row level security;

-- Open read and insert/update for the anon key. This is a public, unmoderated
-- leaderboard and feed for a small game. Lock it down or add a captcha /
-- edge function if you open your project to a large audience.
drop policy if exists "idolstar_scores_read" on public.idolstar_scores;
create policy "idolstar_scores_read" on public.idolstar_scores
  for select to anon using (true);

drop policy if exists "idolstar_scores_insert" on public.idolstar_scores;
create policy "idolstar_scores_insert" on public.idolstar_scores
  for insert to anon with check (score between 0 and 100000);

drop policy if exists "idolstar_scores_update" on public.idolstar_scores;
create policy "idolstar_scores_update" on public.idolstar_scores
  for update to anon using (true) with check (score between 0 and 100000);

drop policy if exists "idolstar_posts_read" on public.idolstar_posts;
create policy "idolstar_posts_read" on public.idolstar_posts
  for select to anon using (true);

drop policy if exists "idolstar_posts_insert" on public.idolstar_posts;
create policy "idolstar_posts_insert" on public.idolstar_posts
  for insert to anon with check (char_length(text) between 1 and 160);

-- Optional housekeeping: keep only the latest 500 posts.
-- delete from public.idolstar_posts where created_at < now() - interval '30 days';
