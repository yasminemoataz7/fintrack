-- =====================================================================
-- 008  Groups & split expenses helpers  (M4)
-- Run after 007 in the Supabase SQL Editor.
--
-- Groups are online-only (not in the offline sync), so the app calls these
-- functions directly:
--   group_member_list          members of a group with name + email
--   add_group_member_by_email  creator adds an existing FinTrack user
--   add_shared_expense         expense + splits in one transaction,
--                              shares must add up to the amount
-- =====================================================================

-- Members of a group with their name and email. Emails live in auth.users,
-- which the app can't read, so this runs as security definer and first
-- checks the caller is in the group.
create or replace function public.group_member_list(p_group_id uuid)
returns table (user_id uuid, full_name text, email text, joined_at timestamptz)
language plpgsql
security definer
stable
set search_path = ''
as $$
begin
  if not public.is_group_member(p_group_id) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;

  return query
    select m.user_id, p.full_name, u.email::text, m.joined_at
    from public.group_members m
    join auth.users u on u.id = m.user_id
    left join public.profiles p on p.id = m.user_id
    where m.group_id = p_group_id
    order by m.joined_at;
end;
$$;

-- The group creator adds someone by the email they signed up with.
-- Errors: not_allowed, user_not_found, already_member.
create or replace function public.add_group_member_by_email(p_group_id uuid, p_email text)
returns json
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_name text;
begin
  if not public.is_group_creator(p_group_id) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;

  select id into v_user from auth.users where lower(email) = lower(trim(p_email));
  if v_user is null then
    raise exception 'user_not_found';
  end if;

  if exists (select 1 from public.group_members where group_id = p_group_id and user_id = v_user) then
    raise exception 'already_member';
  end if;

  insert into public.group_members (group_id, user_id) values (p_group_id, v_user);
  select full_name into v_name from public.profiles where id = v_user;

  return json_build_object('user_id', v_user, 'full_name', v_name);
end;
$$;

-- Saves a shared expense and its splits together (all or nothing).
-- p_splits: [{"user_id": "...", "share": 12.50, "percentage": 25}, ...]
create or replace function public.add_shared_expense(
  p_group_id    uuid,
  p_paid_by     uuid,
  p_amount      numeric,
  p_description text,
  p_split_type  text,
  p_occurred_at timestamptz,
  p_splits      jsonb
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id    uuid;
  v_total numeric(12,2);
  v_pct   numeric;
begin
  if not public.is_group_member(p_group_id) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  if p_amount is null or p_amount <= 0 then
    raise exception 'invalid_amount';
  end if;
  if p_occurred_at > now() + interval '1 day' then
    raise exception 'date_in_future';
  end if;
  if not exists (select 1 from public.group_members where group_id = p_group_id and user_id = p_paid_by) then
    raise exception 'payer_not_member';
  end if;
  if jsonb_array_length(coalesce(p_splits, '[]'::jsonb)) = 0 then
    raise exception 'no_splits';
  end if;

  -- Everyone in the split must be in the group.
  if exists (
    select 1 from jsonb_array_elements(p_splits) s
    where not exists (
      select 1 from public.group_members m
      where m.group_id = p_group_id and m.user_id = (s->>'user_id')::uuid
    )
  ) then
    raise exception 'split_user_not_member';
  end if;

  select coalesce(sum((s->>'share')::numeric(12,2)), 0) into v_total
  from jsonb_array_elements(p_splits) s;
  if v_total <> round(p_amount, 2) then
    raise exception 'split_total_mismatch';
  end if;

  if p_split_type = 'percentage' then
    select coalesce(sum((s->>'percentage')::numeric), 0) into v_pct
    from jsonb_array_elements(p_splits) s;
    if round(v_pct, 2) <> 100 then
      raise exception 'percentage_total_mismatch';
    end if;
  end if;

  insert into public.shared_expenses (group_id, paid_by, amount, description, split_type, occurred_at, created_by)
  values (p_group_id, p_paid_by, round(p_amount, 2), nullif(trim(p_description), ''), p_split_type,
          coalesce(p_occurred_at, now()), auth.uid())
  returning id into v_id;

  insert into public.expense_splits (expense_id, user_id, share, percentage)
  select v_id, (s->>'user_id')::uuid, (s->>'share')::numeric(12,2), (s->>'percentage')::numeric(5,2)
  from jsonb_array_elements(p_splits) s;

  return v_id;
end;
$$;

grant execute on function public.group_member_list(uuid) to authenticated;
grant execute on function public.add_group_member_by_email(uuid, text) to authenticated;
grant execute on function public.add_shared_expense(uuid, uuid, numeric, text, text, timestamptz, jsonb) to authenticated;

-- Indexes for the group screens.
create index if not exists shared_expenses_group_idx on public.shared_expenses (group_id);
create index if not exists settlements_group_idx     on public.settlements (group_id);
create index if not exists expense_splits_expense_idx on public.expense_splits (expense_id);
