create extension if not exists pgcrypto;

create type public.member_role as enum ('member', 'admin');
create type public.member_status as enum ('active', 'pending', 'suspended', 'inactive');
create type public.profile_change_status as enum ('pending', 'approved', 'rejected');

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  membership_number text unique not null default (
    'EV-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8))
  ),
  full_name text not null default '',
  email text not null default '',
  phone text not null default '',
  gender text not null default '',
  date_of_birth date,
  national_id text not null default '',
  address text not null default '',
  district text not null default '',
  occupation text not null default '',
  membership_category text not null default 'Standard',
  status public.member_status not null default 'pending',
  role public.member_role not null default 'member',
  joined_at timestamptz not null default now(),
  avatar_path text,
  next_of_kin_name text not null default '',
  next_of_kin_relationship text not null default '',
  next_of_kin_phone text not null default '',
  next_of_kin_address text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.savings (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.profiles (id) on delete cascade,
  amount numeric(14, 2) not null check (amount > 0),
  contribution_type text not null default 'Monthly contribution',
  reference text not null unique default ('SAV-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10))),
  contributed_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table public.loans (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.profiles (id) on delete cascade,
  principal numeric(14, 2) not null check (principal > 0),
  balance numeric(14, 2) not null check (balance >= 0),
  interest_rate numeric(5, 2) not null default 0 check (interest_rate >= 0),
  purpose text not null default '',
  status text not null default 'pending' check (status in ('pending', 'active', 'completed', 'rejected')),
  due_date date,
  created_at timestamptz not null default now()
);

create table public.repayments (
  id uuid primary key default gen_random_uuid(),
  loan_id uuid not null references public.loans (id) on delete cascade,
  member_id uuid not null references public.profiles (id) on delete cascade,
  amount numeric(14, 2) not null check (amount > 0),
  paid_at timestamptz not null default now(),
  reference text not null unique default ('REP-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10)))
);

create table public.transactions (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.profiles (id) on delete cascade,
  type text not null check (type in ('deposit', 'withdrawal', 'loan_disbursement', 'loan_repayment')),
  amount numeric(14, 2) not null check (amount > 0),
  description text not null default '',
  reference text not null unique default ('TXN-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10))),
  created_at timestamptz not null default now()
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  member_id uuid references public.profiles (id) on delete cascade,
  title text not null,
  message text not null,
  category text not null default 'general',
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.profile_change_requests (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.profiles (id) on delete cascade,
  changes jsonb not null check (jsonb_typeof(changes) = 'object'),
  status public.profile_change_status not null default 'pending',
  reviewed_by uuid references public.profiles (id),
  reviewed_at timestamptz,
  review_note text,
  created_at timestamptz not null default now()
);

create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles (id) on delete set null,
  member_id uuid references public.profiles (id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index savings_member_date_idx on public.savings (member_id, contributed_at desc);
create index loans_member_created_idx on public.loans (member_id, created_at desc);
create index repayments_member_date_idx on public.repayments (member_id, paid_at desc);
create index transactions_member_date_idx on public.transactions (member_id, created_at desc);
create index notifications_member_date_idx on public.notifications (member_id, created_at desc);
create index profiles_search_idx on public.profiles (lower(full_name), membership_number, phone);

create or replace function public.is_active_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = (select auth.uid())
      and role = 'admin'
      and status = 'active'
  );
$$;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create or replace function public.protect_profile_fields()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_active_admin() and (
    new.role is distinct from old.role
    or new.status is distinct from old.status
    or new.membership_number is distinct from old.membership_number
    or new.full_name is distinct from old.full_name
    or new.gender is distinct from old.gender
    or new.date_of_birth is distinct from old.date_of_birth
    or new.national_id is distinct from old.national_id
    or new.membership_category is distinct from old.membership_category
    or new.joined_at is distinct from old.joined_at
  ) then
    raise exception 'Changes to identity and membership fields require administrator approval';
  end if;
  return new;
end;
$$;

create or replace function public.record_profile_audit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  changed_fields jsonb;
begin
  select coalesce(jsonb_agg(key), '[]'::jsonb)
  into changed_fields
  from jsonb_each(to_jsonb(old)) as old_row
  join jsonb_each(to_jsonb(new)) as new_row using (key)
  where old_row.value is distinct from new_row.value
    and key not in ('updated_at');

  if changed_fields <> '{}'::jsonb then
    insert into public.audit_logs (actor_id, member_id, action, entity_type, entity_id, details)
    values (auth.uid(), new.id, 'profile_updated', 'profile', new.id, changed_fields);
  end if;
  return new;
end;
$$;

create or replace function public.review_profile_change(request_id uuid, decision public.profile_change_status, review_note text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  change_request public.profile_change_requests%rowtype;
  allowed_keys text[] := array['full_name', 'gender', 'date_of_birth', 'national_id'];
  change_key text;
begin
  if not public.is_active_admin() then
    raise exception 'Administrator access required';
  end if;
  if decision not in ('approved', 'rejected') then
    raise exception 'Invalid review decision';
  end if;

  select * into change_request
  from public.profile_change_requests
  where id = request_id and status = 'pending'
  for update;
  if not found then
    raise exception 'Pending profile change request not found';
  end if;

  if decision = 'approved' then
    for change_key in select jsonb_object_keys(change_request.changes)
    loop
      if not change_key = any(allowed_keys) then
        raise exception 'Unsupported profile field: %', change_key;
      end if;
    end loop;
    if change_request.changes ? 'full_name'
      and (length(trim(change_request.changes ->> 'full_name')) not between 2 and 120) then
      raise exception 'Full name must be between 2 and 120 characters';
    end if;
    update public.profiles
    set full_name = coalesce(change_request.changes ->> 'full_name', full_name),
        gender = coalesce(change_request.changes ->> 'gender', gender),
        date_of_birth = case when change_request.changes ? 'date_of_birth'
          then nullif(change_request.changes ->> 'date_of_birth', '')::date
          else date_of_birth end,
        national_id = coalesce(change_request.changes ->> 'national_id', national_id)
    where id = change_request.member_id;
  end if;

  update public.profile_change_requests
  set status = decision, reviewed_by = auth.uid(), reviewed_at = now(), review_note = review_note
  where id = change_request.id;

  insert into public.audit_logs (actor_id, member_id, action, entity_type, entity_id, details)
  values (
    auth.uid(),
    change_request.member_id,
    'profile_change_' || decision::text,
    'profile_change_request',
    change_request.id,
    jsonb_build_object('fields', (select coalesce(jsonb_agg(key), '[]'::jsonb) from jsonb_object_keys(change_request.changes) as key))
  );
end;
$$;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, email, phone, status)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'phone', ''),
    'pending'
  );
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

create trigger profiles_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

create trigger profiles_protect_fields
before update on public.profiles
for each row execute function public.protect_profile_fields();

create trigger profiles_audit
after update on public.profiles
for each row execute function public.record_profile_audit();

alter table public.profiles enable row level security;
alter table public.savings enable row level security;
alter table public.loans enable row level security;
alter table public.repayments enable row level security;
alter table public.transactions enable row level security;
alter table public.notifications enable row level security;
alter table public.profile_change_requests enable row level security;
alter table public.audit_logs enable row level security;

create policy "Members read own profile; admins read all"
on public.profiles for select to authenticated
using ((select auth.uid()) = id or (select public.is_active_admin()));

create policy "Members update own editable profile; admins update all"
on public.profiles for update to authenticated
using ((select auth.uid()) = id or (select public.is_active_admin()))
with check ((select auth.uid()) = id or (select public.is_active_admin()));

create policy "Admins register profiles"
on public.profiles for insert to authenticated
with check ((select public.is_active_admin()));

create policy "Members read own savings; admins read all"
on public.savings for select to authenticated
using (member_id = (select auth.uid()) or (select public.is_active_admin()));

create policy "Admins manage savings"
on public.savings for all to authenticated
using ((select public.is_active_admin()))
with check ((select public.is_active_admin()));

create policy "Members read own loans; admins read all"
on public.loans for select to authenticated
using (member_id = (select auth.uid()) or (select public.is_active_admin()));

create policy "Admins manage loans"
on public.loans for all to authenticated
using ((select public.is_active_admin()))
with check ((select public.is_active_admin()));

create policy "Members read own repayments; admins read all"
on public.repayments for select to authenticated
using (member_id = (select auth.uid()) or (select public.is_active_admin()));

create policy "Admins manage repayments"
on public.repayments for all to authenticated
using ((select public.is_active_admin()))
with check ((select public.is_active_admin()));

create policy "Members read own transactions; admins read all"
on public.transactions for select to authenticated
using (member_id = (select auth.uid()) or (select public.is_active_admin()));

create policy "Admins manage transactions"
on public.transactions for all to authenticated
using ((select public.is_active_admin()))
with check ((select public.is_active_admin()));

create policy "Members read own notifications; admins manage all"
on public.notifications for select to authenticated
using (member_id = (select auth.uid()) or (select public.is_active_admin()));

create policy "Members mark own notifications read"
on public.notifications for update to authenticated
using (member_id = (select auth.uid()))
with check (member_id = (select auth.uid()));

create policy "Admins send notifications"
on public.notifications for insert to authenticated
with check ((select public.is_active_admin()));

create policy "Members submit profile changes; admins read all"
on public.profile_change_requests for select to authenticated
using (member_id = (select auth.uid()) or (select public.is_active_admin()));

create policy "Members submit own profile changes"
on public.profile_change_requests for insert to authenticated
with check (member_id = (select auth.uid()) and status = 'pending');

create policy "Admins review profile changes"
on public.profile_change_requests for update to authenticated
using ((select public.is_active_admin()))
with check ((select public.is_active_admin()));

create policy "Admins read audit log"
on public.audit_logs for select to authenticated
using ((select public.is_active_admin()));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('member-avatars', 'member-avatars', false, 3145728, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
set public = false, file_size_limit = 3145728, allowed_mime_types = excluded.allowed_mime_types;

create policy "Members read own avatar"
on storage.objects for select to authenticated
using (bucket_id = 'member-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Members upload own avatar"
on storage.objects for insert to authenticated
with check (bucket_id = 'member-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Members update own avatar"
on storage.objects for update to authenticated
using (bucket_id = 'member-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'member-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Members delete own avatar"
on storage.objects for delete to authenticated
using (bucket_id = 'member-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
