-- FinTrack migration 003: finish onboarding in one step.
-- Saves the profile answers AND creates the first wallet together:
-- either both are saved or neither is.
-- Run once in Supabase → SQL Editor (safe to run again).

create or replace function public.complete_onboarding(
  p_university        text,
  p_monthly_allowance numeric,
  p_allowance_day     integer,
  p_wallet_name       text,
  p_wallet_type       text,
  p_wallet_balance    numeric
)
returns void
language plpgsql
security invoker          -- runs as the user, so RLS still applies
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'Not signed in';
  end if;

  update public.profiles
     set university        = p_university,  --awel haga hena b save answers
         monthly_allowance = p_monthly_allowance,
         allowance_day     = p_allowance_day,
         onboarding_done   = true
   where id = uid;

  -- Only create the first wallet once (safe if the app retries).
  if not exists (  --check first if the user has wallet
    select 1 from public.wallets where user_id = uid and deleted_at is null
  ) then
    insert into public.wallets (user_id, name, type, balance)  --create baa first wallet lw hwa tl3 m3ndosh
    values (uid, p_wallet_name, p_wallet_type, p_wallet_balance);
  end if;
end;
$$;
--allow signed in users to run this function
grant execute on function public.complete_onboarding(text, numeric, integer, text, text, numeric)
  to authenticated;
