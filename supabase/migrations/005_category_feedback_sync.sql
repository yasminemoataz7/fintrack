-- FinTrack migration 005: keep category_feedback on the phone (offline) so
-- auto-categorisation can learn from the user's choices without internet.
-- Run once in Supabase → SQL Editor (safe to run again).

alter table public.category_feedback
  add column if not exists deleted_at timestamptz;

create index if not exists category_feedback_server_updated_at_idx
  on public.category_feedback (server_updated_at);

notify pgrst, 'reload schema';
