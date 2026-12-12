-- The Retention Engine: core schema
-- Supports the prototype's data: accounts, team, milestone definitions, milestone
-- confirmations, product-detected milestones, touchpoints (logged and planned),
-- comments, and the baseline metrics and customer quotes.
--
-- Account details (name, ARR, seats, sign-up date) are written by a sync job from
-- the CRM, billing and product analytics, using the service role. The onboarding
-- team writes only its own records: confirmations, touchpoints, comments, owners.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Team
-- ---------------------------------------------------------------------------
create table public.team_members (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid unique references auth.users (id) on delete set null,  -- null until they sign in
  display_name text not null,
  role         text not null check (role in ('csm', 'onboarding_lead', 'solutions_engineer', 'admin')),
  active       boolean not null default true,
  created_at   timestamptz not null default now()
);
comment on table public.team_members is 'The vendor''s onboarding team. Replaces team.json and the hard-coded "You".';

-- ---------------------------------------------------------------------------
-- Reference data
-- ---------------------------------------------------------------------------
create table public.milestone_definitions (
  id                    text primary key,                 -- 'm1' … 'm5'
  position              smallint not null unique,
  title                 text not null,
  detail                text not null,
  due_label             text not null,                    -- 'Week 1'
  due_day               smallint not null,                -- 7
  why                   text,
  in_overview           boolean not null default true,
  counts_for_activation boolean not null default false    -- m2–m4
);
comment on table public.milestone_definitions is 'The five activation milestones (baseline.json → milestones).';

create table public.baseline_metrics (
  id     text primary key,                                -- 'churn90'
  label  text not null,
  value  text not null,                                   -- '30%'
  note   text,
  tone   text check (tone in ('good', 'warn', 'bad')),
  source text not null default 'research'
);
comment on table public.baseline_metrics is 'The three real research numbers (30%, 22%, 1.4).';

create table public.customer_quotes (
  id        text primary key,                             -- 'q1'
  body      text not null,
  speaker   text not null,                                -- 'Ops lead'
  churn_day smallint
);

-- ---------------------------------------------------------------------------
-- Accounts (written by the CRM / billing / product sync)
-- ---------------------------------------------------------------------------
create table public.accounts (
  id            text primary key,                         -- 'ACC-1447'; the one account key
  crm_id        text unique,
  billing_id    text unique,
  product_id    text unique,
  name          text not null,
  segment       text not null default 'Enterprise',
  signed_up_on  date not null,                            -- the "day" is worked out from this
  arr           numeric(12, 2) check (arr >= 0),
  seats_active  integer not null default 0 check (seats_active >= 0),
  path_week     smallint check (path_week between 1 and 3),
  owner_id      uuid references public.team_members (id) on delete set null,
  churned_on    date,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  check (churned_on is null or churned_on >= signed_up_on)
);
create index accounts_owner_idx on public.accounts (owner_id);
create index accounts_signed_up_idx on public.accounts (signed_up_on);

-- ---------------------------------------------------------------------------
-- What the team records
-- ---------------------------------------------------------------------------
create table public.milestone_confirmations (
  id              uuid primary key default gen_random_uuid(),
  account_id      text not null references public.accounts (id) on delete cascade,
  milestone_id    text not null references public.milestone_definitions (id),
  reached_on      date not null,
  source          text not null check (source in ('product', 'call', 'email', 'other')),
  customer_agrees boolean not null default false,
  note            text check (char_length(note) <= 2000),
  confirmed_by    uuid references public.team_members (id) on delete set null,  -- null = product event (m1 only)
  confirmed_at    timestamptz not null default now(),
  unique (account_id, milestone_id),
  -- a person must confirm every milestone except workspace set-up, with the customer's agreement
  check (milestone_id = 'm1' or (confirmed_by is not null and customer_agrees))
);
comment on table public.milestone_confirmations is 'One row per milestone a person has confirmed. Product signals alone never land here.';

create table public.product_signals (
  id           uuid primary key default gen_random_uuid(),
  account_id   text not null references public.accounts (id) on delete cascade,
  milestone_id text not null references public.milestone_definitions (id),
  detected_on  date not null,
  note         text,
  status       text not null default 'open' check (status in ('open', 'confirmed', 'dismissed')),
  created_at   timestamptz not null default now()
);
create unique index product_signals_one_open_idx
  on public.product_signals (account_id, milestone_id) where status = 'open';
comment on table public.product_signals is 'Milestones the product spotted that still need a person to confirm ("Needs confirming").';

create table public.touchpoints (
  id          uuid primary key default gen_random_uuid(),
  account_id  text not null references public.accounts (id) on delete cascade,
  occurred_on date not null,
  type        text not null check (type in ('CSM call', 'Email', 'In-app prompt', 'Product event', 'Check')),
  summary     text not null check (char_length(summary) between 1 and 500),
  outcome     text check (char_length(outcome) <= 200),
  logged_by   uuid references public.team_members (id) on delete set null,  -- null = product event
  created_at  timestamptz not null default now()
);
create index touchpoints_account_idx on public.touchpoints (account_id, occurred_on desc);
comment on table public.touchpoints is 'The touchpoint log on the Account page.';

create table public.planned_touchpoints (
  id         uuid primary key default gen_random_uuid(),
  account_id text not null references public.accounts (id) on delete cascade,
  due_on     date not null,
  type       text not null check (type in ('CSM call', 'Email', 'Check')),
  title      text not null check (char_length(title) between 1 and 200),
  detail     text check (char_length(detail) <= 1000),
  owner_id   uuid references public.team_members (id) on delete set null,  -- null = account owner
  done_at    timestamptz,
  done_by    uuid references public.team_members (id) on delete set null,
  created_at timestamptz not null default now()
);
create unique index planned_touchpoints_one_open_idx
  on public.planned_touchpoints (account_id) where done_at is null;
comment on table public.planned_touchpoints is 'The next touchpoint per account (one open at a time); drives My week.';

create table public.comments (
  id           uuid primary key default gen_random_uuid(),
  account_id   text not null references public.accounts (id) on delete cascade,
  milestone_id text references public.milestone_definitions (id),  -- null = general comment
  author_id    uuid references public.team_members (id) on delete set null,
  body         text not null check (char_length(body) between 1 and 2000),
  created_at   timestamptz not null default now(),
  edited_at    timestamptz
);
create index comments_account_idx on public.comments (account_id, created_at desc);

-- ---------------------------------------------------------------------------
-- updated_at on accounts
-- ---------------------------------------------------------------------------
create function public.touch_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger accounts_touch before update on public.accounts
  for each row execute function public.touch_updated_at();

-- Confirming a milestone closes its open product signal
create function public.close_signal_on_confirm() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.product_signals
     set status = 'confirmed'
   where account_id = new.account_id and milestone_id = new.milestone_id and status = 'open';
  return new;
end $$;

create trigger confirmations_close_signal after insert on public.milestone_confirmations
  for each row execute function public.close_signal_on_confirm();

-- ---------------------------------------------------------------------------
-- The tracker's rules, computed in one place
-- ---------------------------------------------------------------------------
create view public.account_status with (security_invoker = true) as
with base as (
  select
    a.*,
    (current_date - a.signed_up_on) as day,
    exists (select 1 from public.milestone_confirmations c
             where c.account_id = a.id and c.milestone_id = 'm2')
      or exists (select 1 from public.product_signals s
             where s.account_id = a.id and s.milestone_id = 'm2' and s.status = 'open') as aha_reached,
    (select count(*) from public.milestone_confirmations c
       join public.milestone_definitions d on d.id = c.milestone_id
      where c.account_id = a.id and d.counts_for_activation) as activation_confirmed,
    (select count(*) from public.milestone_definitions d where d.counts_for_activation) as activation_total
  from public.accounts a
),
flagged as (
  select b.*,
    case
      when not b.aha_reached and b.day >= 7                     then 'no_aha_yet'
      when b.aha_reached and b.seats_active <= 1 and b.day >= 8 then 'buyer_only'
      else 'on_track'
    end as flag
  from base b
)
select
  f.id, f.name, f.segment, f.signed_up_on, f.day, f.arr, f.seats_active, f.path_week,
  f.owner_id, f.churned_on, f.aha_reached, f.flag,
  -- followed up: a person logged a touchpoint since the flag started (day 7 or 8)
  -- and nothing is due yet (logging one closes the plan and schedules the next)
  (f.flag <> 'on_track'
   and p.id is not null and p.due_on > current_date + 1
   and exists (
     select 1 from public.touchpoints t
      where t.account_id = f.id and t.logged_by is not null
        and t.occurred_on >= f.signed_up_on + case f.flag when 'no_aha_yet' then 7 else 8 end
  )) as followed_up,
  p.id     as next_touchpoint_id,
  p.due_on as next_touchpoint_due,
  p.title  as next_touchpoint_title,
  p.type   as next_touchpoint_type,
  (p.id is null or p.due_on <= current_date + 1) as needs_touchpoint,
  greatest(current_date - p.due_on, 0)           as days_overdue,
  f.activation_confirmed,
  f.activation_total,
  (f.activation_confirmed = f.activation_total)  as activated
from flagged f
left join public.planned_touchpoints p on p.account_id = f.id and p.done_at is null;
comment on view public.account_status is 'One row per account with the Account tracker''s flags. Same rules as AccountTracker.dc.html.';

-- ---------------------------------------------------------------------------
-- Access rules (row level security)
-- Only signed-in, active team members can read or write. Account details are
-- written by the sync job (service role, which bypasses RLS).
-- ---------------------------------------------------------------------------
create function public.current_member_id() returns uuid
language sql stable security definer set search_path = '' as $$
  select id from public.team_members where user_id = auth.uid() and active
$$;

create function public.is_team_member() returns boolean
language sql stable security definer set search_path = '' as $$
  select public.current_member_id() is not null
$$;

create function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.team_members
                  where user_id = auth.uid() and active and role = 'admin')
$$;

alter table public.team_members            enable row level security;
alter table public.milestone_definitions   enable row level security;
alter table public.baseline_metrics        enable row level security;
alter table public.customer_quotes         enable row level security;
alter table public.accounts                enable row level security;
alter table public.milestone_confirmations enable row level security;
alter table public.product_signals         enable row level security;
alter table public.touchpoints             enable row level security;
alter table public.planned_touchpoints     enable row level security;
alter table public.comments                enable row level security;

-- Nothing for anonymous visitors
revoke all on all tables in schema public from anon;

-- Read: every team member sees every table
create policy "team reads" on public.team_members            for select to authenticated using (public.is_team_member());
create policy "team reads" on public.milestone_definitions   for select to authenticated using (public.is_team_member());
create policy "team reads" on public.baseline_metrics        for select to authenticated using (public.is_team_member());
create policy "team reads" on public.customer_quotes         for select to authenticated using (public.is_team_member());
create policy "team reads" on public.accounts                for select to authenticated using (public.is_team_member());
create policy "team reads" on public.milestone_confirmations for select to authenticated using (public.is_team_member());
create policy "team reads" on public.product_signals         for select to authenticated using (public.is_team_member());
create policy "team reads" on public.touchpoints             for select to authenticated using (public.is_team_member());
create policy "team reads" on public.planned_touchpoints     for select to authenticated using (public.is_team_member());
create policy "team reads" on public.comments                for select to authenticated using (public.is_team_member());

-- Admins manage the team
create policy "admins manage team" on public.team_members for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Accounts: the team may only reassign the owner (column grant below)
create policy "team reassigns owner" on public.accounts for update to authenticated
  using (public.is_team_member()) with check (public.is_team_member());
revoke insert, update, delete on public.accounts from authenticated;
grant update (owner_id) on public.accounts to authenticated;

-- Confirmations: recorded as yourself; only admins may undo one
create policy "team confirms as self" on public.milestone_confirmations for insert to authenticated
  with check (public.is_team_member() and confirmed_by = public.current_member_id());
create policy "admins undo confirmations" on public.milestone_confirmations for delete to authenticated
  using (public.is_admin());

-- Product signals: the team can dismiss one
create policy "team dismisses signals" on public.product_signals for update to authenticated
  using (public.is_team_member()) with check (public.is_team_member());
revoke insert, update, delete on public.product_signals from authenticated;
grant update (status) on public.product_signals to authenticated;

-- Touchpoints: logged as yourself, never edited (it is a log)
create policy "team logs as self" on public.touchpoints for insert to authenticated
  with check (public.is_team_member() and logged_by = public.current_member_id());

-- Planned touchpoints: any team member plans, reassigns or marks done
create policy "team plans" on public.planned_touchpoints for insert to authenticated
  with check (public.is_team_member());
create policy "team updates plans" on public.planned_touchpoints for update to authenticated
  using (public.is_team_member()) with check (public.is_team_member());

-- Comments: written as yourself; only the author edits or deletes
create policy "team comments as self" on public.comments for insert to authenticated
  with check (public.is_team_member() and author_id = public.current_member_id());
create policy "authors edit" on public.comments for update to authenticated
  using (author_id = public.current_member_id()) with check (author_id = public.current_member_id());
create policy "authors delete" on public.comments for delete to authenticated
  using (author_id = public.current_member_id());

grant select on public.account_status to authenticated;
revoke all on public.account_status from anon;
