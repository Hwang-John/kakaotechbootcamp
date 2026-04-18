create table if not exists public.users (
  id text primary key,
  name text not null unique,
  remaining_money bigint not null default 10000000,
  created_at timestamptz not null default now()
);

create table if not exists public.teams (
  id text primary key,
  name text not null unique,
  total_investment bigint not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.investments (
  id text primary key,
  user_name text not null references public.users(id) on delete cascade,
  team_id text not null references public.teams(id) on delete cascade,
  amount bigint not null check (amount > 0),
  created_at timestamptz not null default now()
);

create table if not exists public.settings (
  key text primary key,
  value jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists settings_touch_updated_at on public.settings;
create trigger settings_touch_updated_at
before update on public.settings
for each row
execute function public.touch_updated_at();

create or replace function public.process_investment(
  p_user text,
  p_team_id text,
  p_amount bigint
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_is_open boolean := true;
  v_user users%rowtype;
  v_team teams%rowtype;
  v_investment_id text := p_user || '_' || p_team_id;
begin
  if p_amount is null or p_amount <= 0 or mod(p_amount, 100000) <> 0 then
    raise exception '10만원 단위로만 투자할 수 있습니다';
  end if;

  select coalesce((value ->> 'isOpen')::boolean, true)
    into v_is_open
  from public.settings
  where key = 'investment';

  if not v_is_open then
    raise exception '투자가 종료되었습니다.';
  end if;

  if exists (select 1 from public.investments where id = v_investment_id) then
    raise exception '이미 투자한 팀입니다';
  end if;

  select *
    into v_user
  from public.users
  where id = p_user
  for update;

  if not found then
    raise exception '사용자 정보를 찾을 수 없습니다';
  end if;

  select *
    into v_team
  from public.teams
  where id = p_team_id
  for update;

  if not found then
    raise exception '팀 정보를 찾을 수 없습니다';
  end if;

  if v_team.name = p_user then
    raise exception '본인의 팀은 투자할 수 없습니다';
  end if;

  if v_user.remaining_money < p_amount then
    raise exception '잔액이 부족합니다';
  end if;

  update public.users
  set remaining_money = remaining_money - p_amount
  where id = p_user;

  update public.teams
  set total_investment = total_investment + p_amount
  where id = p_team_id;

  insert into public.investments (id, user_name, team_id, amount)
  values (v_investment_id, p_user, p_team_id, p_amount);
end;
$$;

create or replace function public.delete_team_with_refund(p_team_id text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.users u
  set remaining_money = u.remaining_money + refunds.total_amount
  from (
    select user_name, sum(amount)::bigint as total_amount
    from public.investments
    where team_id = p_team_id
    group by user_name
  ) refunds
  where u.id = refunds.user_name;

  delete from public.investments where team_id = p_team_id;
  delete from public.teams where id = p_team_id;
end;
$$;

create or replace function public.reset_all_data()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from public.investments;
  delete from public.teams;
  delete from public.users;
end;
$$;

alter table public.users enable row level security;
alter table public.teams enable row level security;
alter table public.investments enable row level security;
alter table public.settings enable row level security;

drop policy if exists "public users access" on public.users;
create policy "public users access"
on public.users
for all
to anon, authenticated
using (true)
with check (true);

drop policy if exists "public teams access" on public.teams;
create policy "public teams access"
on public.teams
for all
to anon, authenticated
using (true)
with check (true);

drop policy if exists "public investments access" on public.investments;
create policy "public investments access"
on public.investments
for all
to anon, authenticated
using (true)
with check (true);

drop policy if exists "public settings access" on public.settings;
create policy "public settings access"
on public.settings
for all
to anon, authenticated
using (true)
with check (true);

grant usage on schema public to anon, authenticated;
grant all on public.users to anon, authenticated;
grant all on public.teams to anon, authenticated;
grant all on public.investments to anon, authenticated;
grant all on public.settings to anon, authenticated;
grant execute on function public.process_investment(text, text, bigint) to anon, authenticated;
grant execute on function public.delete_team_with_refund(text) to anon, authenticated;
grant execute on function public.reset_all_data() to anon, authenticated;

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'users'
  ) then
    alter publication supabase_realtime add table public.users;
  end if;

  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'teams'
  ) then
    alter publication supabase_realtime add table public.teams;
  end if;

  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'investments'
  ) then
    alter publication supabase_realtime add table public.investments;
  end if;

  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'settings'
  ) then
    alter publication supabase_realtime add table public.settings;
  end if;
end
$$;

insert into public.settings (key, value)
values
  ('investment', '{"isOpen": true}'::jsonb),
  ('admin', '{"passwordHash": "", "adminPageUrl": "mgmt-x7k9f2.html"}'::jsonb)
on conflict (key) do nothing;
