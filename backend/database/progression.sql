-- Run once in the Supabase SQL editor before deploying Progression.
create table if not exists public.quiz_scores (
  id uuid primary key default gen_random_uuid(),
  fcm_token text not null,
  framework text not null check (framework in ('flutter', 'angular')),
  topic text not null,
  score integer not null check (score >= 0),
  total integer not null check (total > 0 and score <= total),
  created_at timestamptz not null default now()
);

-- Compatibility migration for an earlier quiz_scores schema that used `date`.
alter table public.quiz_scores add column if not exists created_at timestamptz;

do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'quiz_scores'
      and column_name = 'date'
  ) then
    execute 'update public.quiz_scores
             set created_at = coalesce(created_at, "date"::timestamptz)
             where created_at is null';
    execute 'alter table public.quiz_scores
             alter column "date" set default now()';
  end if;
end $$;

update public.quiz_scores set created_at = now() where created_at is null;
alter table public.quiz_scores alter column created_at set default now();
alter table public.quiz_scores alter column created_at set not null;

create index if not exists quiz_scores_user_framework_date_idx
  on public.quiz_scores (fcm_token, framework, created_at desc);

create table if not exists public.mastery_events (
  id uuid primary key default gen_random_uuid(),
  fcm_token text not null,
  concept_id uuid not null references public.concepts(id) on delete cascade,
  mastered_at timestamptz not null default now(),
  unique (fcm_token, concept_id)
);

create index if not exists mastery_events_user_date_idx
  on public.mastery_events (fcm_token, mastered_at);
