-- =====================================================================
-- FinTrack – Supabase schema v1

--
-- How to run: Supabase dashboard → SQL Editor → New query → paste → Run.
-- Safe to run on a NEW project. Run once.
--
-- Conventions
--   * Money is numeric(12,2), never float.
--   * IDs are uuid. The app may generate them on the phone (offline-first),
--     otherwise Postgres fills them in.
--   * Every table has created_at / updated_at (auto) and deleted_at
--     (soft delete) so the sync engine can use last-write-wins and
--     sync deletions to other devices.
--   * Row Level Security (RLS) is ON for every table.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 0. Helper: keep updated_at current on every UPDATE
-- ---------------------------------------------------------------------
create or replace function public.set_updated_at()  --bt2ol updates emta ama yhsl ay haga
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;  --return the row new
end;
$$;


-- =====================================================================
-- 1. PROFILES  (M1)
-- One row per user, created automatically on sign-up.
-- =====================================================================
create table public.profiles (
  id                uuid primary key references auth.users (id) on delete cascade, --rofileid must match user id
  full_name         text,
  university        text,
  monthly_allowance numeric(12,2) check (monthly_allowance >= 0), --check msh btkhleeh yenf3 ykon negative
  allowance_day     smallint check (allowance_day between 1 and 31),
  currency          text not null default 'EGP', --default egp
  onboarding_done   boolean not null default false,
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

-- Create a profile row whenever someone signs up
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''  --lzmn ahot path mynf3sh aktb '' we khlas
as $$
begin
  insert into public.profiles (id, full_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name',
             new.raw_user_meta_data ->> 'name')
  );
  return new;
end;
$$;

create trigger on_auth_user_created  --al trigger al bykhleha thsl y3ny
  after insert on auth.users
  for each row execute function public.handle_new_user();


-- =====================================================================
-- 2. WALLETS  (M2)
-- =====================================================================
create table public.wallets (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name           text not null,
  type           text not null check (type in ('cash', 'bank', 'mobile')),
  balance        numeric(12,2) not null default 0,
  allow_negative boolean not null default false,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  deleted_at     timestamptz,
  constraint wallet_balance_not_negative
    check (allow_negative or balance >= 0)
);


-- =====================================================================
-- 3. CATEGORIES  (M2 data, M4 manager screen)
-- user_id NULL = default category visible to everyone.
-- =====================================================================
create table public.categories (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid references auth.users (id) on delete cascade,
  name       text not null,
  icon       text,
  type       text not null check (type in ('income', 'expense')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);


-- =====================================================================
-- 4. TRANSACTIONS  (M2)
-- =====================================================================
create table public.transactions (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users (id) on delete cascade,
  wallet_id     uuid not null references public.wallets (id) on delete cascade,
  category_id   uuid references public.categories (id) on delete set null,
  type          text not null check (type in ('income', 'expense')),
  amount        numeric(12,2) not null check (amount > 0),
  note          text,
  merchant      text,
  occurred_at   timestamptz not null default now(),
  receipt_url   text,
  ai_confidence numeric(4,3) check (ai_confidence between 0 and 1),
  recurring_rule_id uuid,   -- set when created by a recurring rule (FK added below)
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  deleted_at    timestamptz
);


-- =====================================================================
-- 5. TRANSFERS  (M2)
-- =====================================================================
create table public.transfers (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null default auth.uid() references auth.users (id) on delete cascade,
  from_wallet_id uuid not null references public.wallets (id) on delete cascade,
  to_wallet_id   uuid not null references public.wallets (id) on delete cascade,
  amount         numeric(12,2) not null check (amount > 0),
  note           text,
  occurred_at    timestamptz not null default now(),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  deleted_at     timestamptz,
  constraint transfer_different_wallets check (from_wallet_id <> to_wallet_id)
);


-- =====================================================================
-- 6. RECURRING RULES  (M2)
-- Template for rent, transport, subscriptions…
-- =====================================================================
create table public.recurring_rules (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users (id) on delete cascade,
  wallet_id   uuid not null references public.wallets (id) on delete cascade,
  category_id uuid references public.categories (id) on delete set null,
  type        text not null check (type in ('income', 'expense')),
  amount      numeric(12,2) not null check (amount > 0),
  note        text,
  merchant    text,
  frequency   text not null check (frequency in ('daily', 'weekly', 'monthly', 'yearly')),
  next_run_at timestamptz not null,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

alter table public.transactions
  add constraint transactions_recurring_rule_fk
  foreign key (recurring_rule_id) references public.recurring_rules (id) on delete set null;


-- =====================================================================
-- 7. BUDGETS  (M3)
-- month = first day of the month, e.g. 2026-12-01
-- category_id NULL = overall monthly budget
-- =====================================================================
create table public.budgets (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null default auth.uid() references auth.users (id) on delete cascade,
  category_id  uuid references public.categories (id) on delete cascade,
  month        date not null check (extract(day from month) = 1),
  limit_amount numeric(12,2) not null check (limit_amount > 0),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  deleted_at   timestamptz
);

create unique index budgets_one_per_category_month
  on public.budgets (user_id, coalesce(category_id, '00000000-0000-0000-0000-000000000000'::uuid), month)
  where deleted_at is null;


-- =====================================================================
-- 8. SAVINGS GOALS  (M3)
-- goal_contributions also carries user_id: simpler RLS and sync.
-- =====================================================================
create table public.goals (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name          text not null,
  target_amount numeric(12,2) not null check (target_amount > 0),
  deadline      date,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  deleted_at    timestamptz
);

create table public.goal_contributions (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  goal_id    uuid not null references public.goals (id) on delete cascade,
  amount     numeric(12,2) not null check (amount > 0),
  date       date not null default current_date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);


-- =====================================================================
-- 9. GROUPS & SPLIT EXPENSES  (M4)
-- =====================================================================
create table public.groups (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  created_by uuid not null default auth.uid() references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.group_members (
  group_id   uuid not null references public.groups (id) on delete cascade,
  user_id    uuid not null references auth.users (id) on delete cascade,
  joined_at  timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

create table public.shared_expenses (
  id          uuid primary key default gen_random_uuid(),
  group_id    uuid not null references public.groups (id) on delete cascade,
  paid_by     uuid not null references auth.users (id) on delete cascade,
  amount      numeric(12,2) not null check (amount > 0),
  description text,
  split_type  text not null check (split_type in ('equal', 'exact', 'percentage')),
  occurred_at timestamptz not null default now(),
  created_by  uuid not null default auth.uid() references auth.users (id),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz
);

-- share = the amount in EGP this person owes for the expense.
-- (For % splits the app converts the % to an amount before saving;
--  the app validates that shares add up to the expense amount.)
create table public.expense_splits (
  id         uuid primary key default gen_random_uuid(),
  expense_id uuid not null references public.shared_expenses (id) on delete cascade,
  user_id    uuid not null references auth.users (id) on delete cascade,
  share      numeric(12,2) not null check (share >= 0),
  percentage numeric(5,2) check (percentage between 0 and 100),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (expense_id, user_id)
);

create table public.settlements (
  id         uuid primary key default gen_random_uuid(),
  group_id   uuid not null references public.groups (id) on delete cascade,
  from_user  uuid not null references auth.users (id) on delete cascade,
  to_user    uuid not null references auth.users (id) on delete cascade,
  amount     numeric(12,2) not null check (amount > 0),
  settled_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  constraint settlement_different_users check (from_user <> to_user)
);

-- Helper used by RLS: is the current user in this group?
-- security definer avoids infinite recursion in group_members policies.
create or replace function public.is_group_member(gid uuid)
returns boolean
language sql
security definer
stable
set search_path = ''
as $$
  select exists (
    select 1 from public.group_members
    where group_id = gid and user_id = auth.uid()
  );
$$;

-- Helper used by RLS: is the current user the creator of this group?
create or replace function public.is_group_creator(gid uuid)
returns boolean
language sql
security definer
stable
set search_path = ''
as $$
  select exists (
    select 1 from public.groups
    where id = gid and created_by = auth.uid()
  );
$$;

-- When someone creates a group, add them as its first member.
create or replace function public.add_creator_as_member()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.group_members (group_id, user_id)
  values (new.id, new.created_by)
  on conflict do nothing;
  return new;
end;
$$;

create trigger on_group_created
  after insert on public.groups
  for each row execute function public.add_creator_as_member();


-- =====================================================================
-- 10. CATEGORY FEEDBACK  (M1 – training data for auto-categorisation)
-- One row each time the user picks / corrects a category.
-- =====================================================================
create table public.category_feedback (
  id                    uuid primary key default gen_random_uuid(),
  user_id               uuid not null default auth.uid() references auth.users (id) on delete cascade,
  text                  text not null,
  suggested_category_id uuid references public.categories (id) on delete set null,
  chosen_category_id    uuid not null references public.categories (id) on delete cascade,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);


-- =====================================================================
-- 11. updated_at triggers on every table
-- =====================================================================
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
      'create trigger set_updated_at before update on public.%I
         for each row execute function public.set_updated_at();', t);
  end loop;
end;
$$;


-- =====================================================================
-- 12. Indexes (speed up the queries the app runs most)
-- =====================================================================
create index on public.wallets            (user_id);
create index on public.categories         (user_id);
create index on public.transactions       (user_id, occurred_at desc);
create index on public.transactions       (wallet_id);
create index on public.transactions       (category_id);
create index on public.transfers          (user_id, occurred_at desc);
create index on public.recurring_rules    (user_id, next_run_at) where is_active;
create index on public.budgets            (user_id, month);
create index on public.goals              (user_id);
create index on public.goal_contributions (goal_id);
create index on public.group_members      (user_id);
create index on public.shared_expenses    (group_id, occurred_at desc);
create index on public.expense_splits     (expense_id);
create index on public.expense_splits     (user_id);
create index on public.settlements        (group_id);
create index on public.category_feedback  (user_id);
-- For sync: "give me everything changed since my last sync"
create index on public.transactions       (user_id, updated_at);
create index on public.wallets            (user_id, updated_at);


-- =====================================================================
-- 13. ROW LEVEL SECURITY
-- (select auth.uid()) is Supabase's recommended fast form.
-- =====================================================================
alter table public.profiles           enable row level security;
alter table public.wallets            enable row level security;
alter table public.categories         enable row level security;
alter table public.transactions       enable row level security;
alter table public.transfers          enable row level security;
alter table public.recurring_rules    enable row level security;
alter table public.budgets            enable row level security;
alter table public.goals              enable row level security;
alter table public.goal_contributions enable row level security;
alter table public.groups             enable row level security;
alter table public.group_members      enable row level security;
alter table public.shared_expenses    enable row level security;
alter table public.expense_splits     enable row level security;
alter table public.settlements        enable row level security;
alter table public.category_feedback  enable row level security;

-- ---- profiles: you see your own profile + people in your groups ----
create policy "profiles: read own or group mates"
  on public.profiles for select to authenticated
  using (
    id = (select auth.uid())
    or exists (
      select 1 from public.group_members me
      join public.group_members them on them.group_id = me.group_id
      where me.user_id = (select auth.uid()) and them.user_id = profiles.id
    )
  );

create policy "profiles: update own"
  on public.profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- ---- simple "only my own rows" tables ----
do $$
declare
  t text;
begin
  foreach t in array array[
    'wallets', 'transactions', 'transfers', 'recurring_rules',
    'budgets', 'goals', 'goal_contributions', 'category_feedback'
  ]
  loop
    execute format($f$
      create policy "%1$s: own rows" on public.%1$I
        for all to authenticated
        using (user_id = (select auth.uid()))
        with check (user_id = (select auth.uid()));
    $f$, t);
  end loop;
end;
$$;

-- ---- categories: read defaults + own; write only own ----
create policy "categories: read defaults and own"
  on public.categories for select to authenticated
  using (user_id is null or user_id = (select auth.uid()));

create policy "categories: insert own"
  on public.categories for insert to authenticated
  with check (user_id = (select auth.uid()));

create policy "categories: update own"
  on public.categories for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "categories: delete own"
  on public.categories for delete to authenticated
  using (user_id = (select auth.uid()));

-- ---- groups ----
create policy "groups: members can read"
  on public.groups for select to authenticated
  using (created_by = (select auth.uid()) or public.is_group_member(id));

create policy "groups: create as yourself"
  on public.groups for insert to authenticated
  with check (created_by = (select auth.uid()));

create policy "groups: creator can update"
  on public.groups for update to authenticated
  using (created_by = (select auth.uid()))
  with check (created_by = (select auth.uid()));

create policy "groups: creator can delete"
  on public.groups for delete to authenticated
  using (created_by = (select auth.uid()));

-- ---- group_members ----
create policy "group_members: members can read"
  on public.group_members for select to authenticated
  using (public.is_group_member(group_id));

create policy "group_members: creator adds members"
  on public.group_members for insert to authenticated
  with check (public.is_group_creator(group_id));

create policy "group_members: creator removes, or leave yourself"
  on public.group_members for delete to authenticated
  using (public.is_group_creator(group_id) or user_id = (select auth.uid()));

-- ---- shared_expenses ----
create policy "shared_expenses: members can read"
  on public.shared_expenses for select to authenticated
  using (public.is_group_member(group_id));

create policy "shared_expenses: members can add"
  on public.shared_expenses for insert to authenticated
  with check (
    public.is_group_member(group_id)
    and created_by = (select auth.uid())
  );

create policy "shared_expenses: creator can update"
  on public.shared_expenses for update to authenticated
  using (created_by = (select auth.uid()))
  with check (created_by = (select auth.uid()) and public.is_group_member(group_id));

create policy "shared_expenses: creator can delete"
  on public.shared_expenses for delete to authenticated
  using (created_by = (select auth.uid()));

-- ---- expense_splits: follow the parent expense's group ----
create policy "expense_splits: group members can read"
  on public.expense_splits for select to authenticated
  using (exists (
    select 1 from public.shared_expenses e
    where e.id = expense_id and public.is_group_member(e.group_id)
  ));

create policy "expense_splits: expense creator can write"
  on public.expense_splits for all to authenticated
  using (exists (
    select 1 from public.shared_expenses e
    where e.id = expense_id and e.created_by = (select auth.uid())
  ))
  with check (exists (
    select 1 from public.shared_expenses e
    where e.id = expense_id and e.created_by = (select auth.uid())
  ));

-- ---- settlements ----
create policy "settlements: members can read"
  on public.settlements for select to authenticated
  using (public.is_group_member(group_id));

create policy "settlements: members record payments involving them"
  on public.settlements for insert to authenticated
  with check (
    public.is_group_member(group_id)
    and (select auth.uid()) in (from_user, to_user)
  );

create policy "settlements: people involved can update"
  on public.settlements for update to authenticated
  using ((select auth.uid()) in (from_user, to_user))
  with check ((select auth.uid()) in (from_user, to_user));


-- =====================================================================
-- 14. STORAGE: private "receipts" bucket  (used by M2's OCR)
-- Files must be saved as  receipts/<user_id>/<file name>
-- =====================================================================
insert into storage.buckets (id, name, public)
values ('receipts', 'receipts', false)
on conflict (id) do nothing;

create policy "receipts: read own"
  on storage.objects for select to authenticated
  using (bucket_id = 'receipts'
         and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "receipts: upload own"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'receipts'
              and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "receipts: delete own"
  on storage.objects for delete to authenticated
  using (bucket_id = 'receipts'
         and (storage.foldername(name))[1] = (select auth.uid())::text);


-- =====================================================================
-- 15. DEFAULT CATEGORIES (user_id = NULL → everyone sees them)
-- icon = Material icon name used in Flutter (Icons.<name>)
-- =====================================================================
insert into public.categories (user_id, name, icon, type) values
  (null, 'Food & Drinks',      'restaurant',        'expense'),
  (null, 'Groceries',          'local_grocery_store','expense'),
  (null, 'Transport',          'directions_bus',    'expense'),
  (null, 'Rent & Housing',     'home',              'expense'),
  (null, 'Mobile & Internet',  'phone_android',     'expense'),
  (null, 'Education',          'school',            'expense'),
  (null, 'Entertainment',      'movie',             'expense'),
  (null, 'Shopping',           'shopping_bag',      'expense'),
  (null, 'Health',             'local_hospital',    'expense'),
  (null, 'Subscriptions',      'subscriptions',     'expense'),
  (null, 'Other',              'more_horiz',        'expense'),
  (null, 'Allowance',          'account_balance_wallet', 'income'),
  (null, 'Freelance',          'laptop',            'income'),
  (null, 'Tutoring',           'menu_book',         'income'),
  (null, 'Gift',               'card_giftcard',     'income'),
  (null, 'Other income',       'attach_money',      'income');

-- Done ✔
