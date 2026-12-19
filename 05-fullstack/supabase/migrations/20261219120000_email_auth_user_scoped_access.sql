-- The Retention Engine: email sign-up and login, and per-user record access
--
-- 1. Every sign-up through Supabase Auth (email + password) becomes a team member.
--    A pre-created team member with the same email is linked instead of duplicated.
-- 2. Every account-linked record carries user_id = the login of the account's owner.
--    It is set by triggers, never trusted from the client, and follows the account
--    when its owner changes.
-- 3. Row level security: a signed-in user sees only rows where user_id = auth.uid().
--    Reference data (milestones, baseline metrics, quotes) is readable by any
--    signed-in user. Anonymous visitors see nothing.

-- ---------------------------------------------------------------------------
-- Team members: email, and a row for every sign-up
-- ---------------------------------------------------------------------------
alter table public.team_members add column email text;
create unique index team_members_email_idx on public.team_members (lower(email));

create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  linked uuid;
begin
  -- link a member an admin created ahead of time with this email
  update public.team_members
     set user_id = new.id
   where lower(email) = lower(new.email) and user_id is null
  returning id into linked;

  if linked is null then
    insert into public.team_members (user_id, email, display_name, role)
    values (
      new.id,
      new.email,
      coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), split_part(new.email, '@', 1)),
      'csm'  -- never taken from sign-up data, so nobody can sign up as admin
    );
  end if;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- user_id on accounts: the owner's login
-- ---------------------------------------------------------------------------
alter table public.accounts add column user_id uuid references auth.users (id) on delete set null;
create index accounts_user_idx on public.accounts (user_id);

update public.accounts a
   set user_id = m.user_id
  from public.team_members m
 where m.id = a.owner_id;

create function public.accounts_set_user_id() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.user_id := (select user_id from public.team_members where id = new.owner_id);
  return new;
end $$;

create trigger accounts_user_id before insert or update of owner_id on public.accounts
  for each row execute function public.accounts_set_user_id();

-- when a member first logs in, their accounts follow them
create function public.member_login_linked() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.accounts set owner_id = owner_id where owner_id = new.id;  -- re-runs accounts_user_id
  return new;
end $$;

create trigger team_members_login_linked after update of user_id on public.team_members
  for each row when (new.user_id is distinct from old.user_id)
  execute function public.member_login_linked();

-- ---------------------------------------------------------------------------
-- user_id on every account-linked table: copied from the account
-- ---------------------------------------------------------------------------
create function public.child_set_user_id() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.user_id := (select user_id from public.accounts where id = new.account_id);
  return new;
end $$;

do $$
declare t text;
begin
  foreach t in array array['milestone_confirmations', 'product_signals', 'touchpoints', 'planned_touchpoints', 'comments'] loop
    execute format('alter table public.%I add column user_id uuid references auth.users (id) on delete set null', t);
    execute format('create index %I on public.%I (user_id)', t || '_user_idx', t);
    execute format('update public.%I c set user_id = a.user_id from public.accounts a where a.id = c.account_id', t);
    execute format('create trigger %I before insert or update of account_id, user_id on public.%I
                    for each row execute function public.child_set_user_id()', t || '_user_id', t);
  end loop;
end $$;

-- when an account changes owner, its records follow
create function public.accounts_cascade_user_id() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.milestone_confirmations set user_id = new.user_id where account_id = new.id;
  update public.product_signals         set user_id = new.user_id where account_id = new.id;
  update public.touchpoints             set user_id = new.user_id where account_id = new.id;
  update public.planned_touchpoints     set user_id = new.user_id where account_id = new.id;
  update public.comments                set user_id = new.user_id where account_id = new.id;
  return new;
end $$;

create trigger accounts_cascade_user_id after update on public.accounts
  for each row when (new.user_id is distinct from old.user_id)
  execute function public.accounts_cascade_user_id();

-- ---------------------------------------------------------------------------
-- Replace the team-wide policies with per-user ones
-- ---------------------------------------------------------------------------
do $$
declare p record;
begin
  for p in select policyname, tablename from pg_policies where schemaname = 'public' loop
    execute format('drop policy %I on public.%I', p.policyname, p.tablename);
  end loop;
end $$;

-- Your own team member row
create policy "own member row" on public.team_members for select to authenticated
  using (user_id = auth.uid());
create policy "edit own name" on public.team_members for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
revoke insert, update, delete on public.team_members from authenticated;
grant update (display_name) on public.team_members to authenticated;

-- Reference data: any signed-in user can read
create policy "signed-in reads" on public.milestone_definitions for select to authenticated using (auth.uid() is not null);
create policy "signed-in reads" on public.baseline_metrics      for select to authenticated using (auth.uid() is not null);
create policy "signed-in reads" on public.customer_quotes       for select to authenticated using (auth.uid() is not null);

-- Accounts: read your own. Handing one to a colleague goes through
-- reassign_account(), since you cannot see their rows.
create policy "own accounts" on public.accounts for select to authenticated
  using (user_id = auth.uid());
revoke update on public.accounts from authenticated;

-- Colleagues you can hand an account to: names only, no records
create function public.list_teammates()
returns table (id uuid, display_name text, role text)
language sql stable security definer set search_path = '' as $$
  select m.id, m.display_name, m.role from public.team_members m
   where m.active and m.user_id is not null and public.is_team_member()
   order by m.display_name
$$;

create function public.reassign_account(p_account_id text, p_new_owner uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.accounts where id = p_account_id and user_id = auth.uid()) then
    raise exception 'You can only hand over your own accounts' using errcode = '42501';
  end if;
  if not exists (select 1 from public.team_members where id = p_new_owner and active and user_id is not null) then
    raise exception 'That person is not an active team member' using errcode = '22023';
  end if;
  update public.accounts set owner_id = p_new_owner where id = p_account_id;
end $$;

revoke all on function public.list_teammates() from public, anon;
revoke all on function public.reassign_account(text, uuid) from public, anon;
grant execute on function public.list_teammates() to authenticated;
grant execute on function public.reassign_account(text, uuid) to authenticated;

-- Account-linked records: read and write only on your own accounts
create policy "own records" on public.milestone_confirmations for select to authenticated using (user_id = auth.uid());
create policy "own records" on public.product_signals         for select to authenticated using (user_id = auth.uid());
create policy "own records" on public.touchpoints             for select to authenticated using (user_id = auth.uid());
create policy "own records" on public.planned_touchpoints     for select to authenticated using (user_id = auth.uid());
create policy "own records" on public.comments                for select to authenticated using (user_id = auth.uid());

create policy "confirm on own accounts" on public.milestone_confirmations for insert to authenticated
  with check (user_id = auth.uid() and confirmed_by = public.current_member_id());
create policy "admins undo on own accounts" on public.milestone_confirmations for delete to authenticated
  using (user_id = auth.uid() and public.is_admin());

create policy "dismiss on own accounts" on public.product_signals for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "log on own accounts" on public.touchpoints for insert to authenticated
  with check (user_id = auth.uid() and logged_by = public.current_member_id());

create policy "plan on own accounts" on public.planned_touchpoints for insert to authenticated
  with check (user_id = auth.uid());
create policy "update plans on own accounts" on public.planned_touchpoints for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "comment on own accounts" on public.comments for insert to authenticated
  with check (user_id = auth.uid() and author_id = public.current_member_id());
create policy "authors edit" on public.comments for update to authenticated
  using (user_id = auth.uid() and author_id = public.current_member_id())
  with check (user_id = auth.uid() and author_id = public.current_member_id());
create policy "authors delete" on public.comments for delete to authenticated
  using (user_id = auth.uid() and author_id = public.current_member_id());

-- The status view runs with the caller's rights, so it shows only your accounts.
-- Expose user_id on it too.
create or replace view public.account_status with (security_invoker = true) as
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
  (f.activation_confirmed = f.activation_total)  as activated,
  f.user_id
from flagged f
left join public.planned_touchpoints p on p.account_id = f.id and p.done_at is null;

grant select on public.account_status to authenticated;
revoke all on public.account_status from anon;
revoke all on all tables in schema public from anon;
