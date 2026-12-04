-- FinTrack migration 006: one trained Naive Bayes model per user (M1, week 6).
-- Written by the Edge Function "train-category-model"; downloaded to the
-- phone by sync so predictions work offline.
-- Run once in Supabase → SQL Editor (safe to run again).

create table if not exists public.category_models (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null unique default auth.uid()
                      references auth.users (id) on delete cascade,
  model             jsonb not null,
  trained_on        integer not null default 0,     -- number of examples
  accuracy          numeric(5,4),                   -- 5-fold CV, null if < 10 examples
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  deleted_at        timestamptz,
  server_updated_at timestamptz not null default clock_timestamp()
);

alter table public.category_models enable row level security;

drop policy if exists "category_models: own rows" on public.category_models;
create policy "category_models: own rows"
  on public.category_models for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop trigger if exists set_updated_at on public.category_models;
create trigger set_updated_at before update on public.category_models
  for each row execute function public.set_updated_at();

create index if not exists category_models_server_updated_at_idx
  on public.category_models (server_updated_at);

notify pgrst, 'reload schema';
