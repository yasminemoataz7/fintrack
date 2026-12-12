-- FinTrack migration 007: what the student does with extra income (M3).
-- One row per income transaction that isn't the allowance:
--   target = 'safe_to_spend' → counted toward safe-to-spend
--   target = 'category'      → added to that category's budget for the
--                              income's month (category_id required by the app;
--                              if the category is deleted it becomes null and
--                              the app asks the student again)
-- Kept offline on the phone like budgets (listed in syncedEntities).
-- Run once in Supabase → SQL Editor (safe to run again).

create table if not exists public.income_allocations (
  id                uuid primary key default gen_random_uuid(),
  user_id           uuid not null default auth.uid()
                      references auth.users (id) on delete cascade,
  transaction_id    uuid not null references public.transactions (id) on delete cascade,
  target            text not null check (target in ('safe_to_spend', 'category')),
  category_id       uuid references public.categories (id) on delete set null,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now(),
  deleted_at        timestamptz,
  server_updated_at timestamptz not null default clock_timestamp()
);

-- One decision per income.
create unique index if not exists income_allocations_one_per_transaction
  on public.income_allocations (user_id, transaction_id)
  where deleted_at is null;

alter table public.income_allocations enable row level security;

drop policy if exists "income_allocations: own rows" on public.income_allocations;
create policy "income_allocations: own rows"
  on public.income_allocations for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop trigger if exists set_updated_at on public.income_allocations;
create trigger set_updated_at before update on public.income_allocations
  for each row execute function public.set_updated_at();

create index if not exists income_allocations_server_updated_at_idx
  on public.income_allocations (server_updated_at);

notify pgrst, 'reload schema';
