-- Marks balance corrections (M2's "Adjust balance") so budgets and reports
-- can skip them. The wallet balance still includes them.
alter table public.transactions
  add column if not exists is_adjustment boolean not null default false;

-- Tell the API about the new column.
notify pgrst, 'reload schema';