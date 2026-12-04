-- FinTrack migration 004: support offline-first sync (M1, week 4).
-- Run once in Supabase → SQL Editor (safe to run again).
--
-- 1. server_updated_at: set by the SERVER on every insert/update. Phones pull
--    "everything changed since my last sync" using this column, so an edit
--    made offline (with an older phone timestamp) is still picked up.
-- 2. Last-write-wins: updated_at comes from the phone that made the edit.
--    If an incoming update is OLDER than what the server already has, it is
--    ignored, so a late-arriving offline edit never overwrites a newer one.

do $$
declare
  t text;
begin
  foreach t in array array[
    'profiles', 'wallets', 'categories', 'transactions', 'transfers',
    'recurring_rules', 'budgets', 'goals', 'goal_contributions',
    'groups', 'group_members', 'shared_expenses', 'expense_splits',
    'settlements', 'category_feedback'
  ]
  loop
    execute format(
      'alter table public.%I add column if not exists server_updated_at
         timestamptz not null default clock_timestamp()', t);
  end loop;
end;
$$;

-- Replaces the helper used by every table's "set_updated_at" trigger.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  if new.updated_at is not distinct from old.updated_at then
    -- Edited without a new timestamp (e.g. in the dashboard): stamp it now.
    new.updated_at := now();
  elsif new.updated_at < old.updated_at then
    -- Last-write-wins: an older edit never overwrites a newer one.
    return null;
  end if;
  new.server_updated_at := clock_timestamp();
  return new;
end;
$$;

-- Fast "changed since" queries for the tables the phone keeps offline.
do $$
declare
  t text;
begin
  foreach t in array array[
    'wallets', 'categories', 'transactions', 'transfers', 'recurring_rules',
    'budgets', 'goals', 'goal_contributions'
  ]
  loop
    execute format(
      'create index if not exists %I on public.%I (server_updated_at)',
      t || '_server_updated_at_idx', t);
  end loop;
end;
$$;

notify pgrst, 'reload schema';
