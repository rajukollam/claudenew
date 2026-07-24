-- SoulSync partner invite-code connection flow.
-- If this project is not linked to the Supabase CLI, run this file in the
-- Supabase SQL Editor before testing the Flutter changes.

create extension if not exists pgcrypto;

create table if not exists public.friend_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  receiver_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'rejected')),
  created_at timestamptz not null default now(),
  check (sender_id <> receiver_id)
);

-- Support databases created by the app's older from_user_id/to_user_id code.
do $$ begin
  if exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'friend_requests' and column_name = 'from_user_id') then
    alter table public.friend_requests rename column from_user_id to sender_id;
  end if;
  if exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'friend_requests' and column_name = 'to_user_id') then
    alter table public.friend_requests rename column to_user_id to receiver_id;
  end if;
end $$;

-- Existing duplicate codes must be cleaned up before this can be created.
create unique index if not exists profiles_invite_code_unique
  on public.profiles (upper(invite_code));
create unique index if not exists friend_requests_pending_pair_unique
  on public.friend_requests (least(sender_id, receiver_id), greatest(sender_id, receiver_id))
  where status = 'pending';

alter table public.profiles enable row level security;
alter table public.friend_requests enable row level security;

do $$ begin
  alter publication supabase_realtime add table public.friend_requests;
exception when duplicate_object then null;
end $$;

drop policy if exists "Authenticated users can read profiles" on public.profiles;
create policy "Authenticated users can read profiles" on public.profiles
  for select to authenticated using (true);

drop policy if exists "Users can read their friend requests" on public.friend_requests;
create policy "Users can read their friend requests" on public.friend_requests
  for select to authenticated using (auth.uid() = sender_id or auth.uid() = receiver_id);

drop policy if exists "Users can send friend requests" on public.friend_requests;
create policy "Users can send friend requests" on public.friend_requests
  for insert to authenticated with check (auth.uid() = sender_id and sender_id <> receiver_id);

drop policy if exists "Receivers can update their friend requests" on public.friend_requests;
drop policy if exists "Receivers can reject their friend requests" on public.friend_requests;
create policy "Receivers can reject their friend requests" on public.friend_requests
  for update to authenticated using (auth.uid() = receiver_id)
  with check (auth.uid() = receiver_id and status = 'rejected');

-- This prevents a partially accepted relationship if one profile update fails.
create or replace function public.accept_partner_request(request_id uuid)
returns void
language plpgsql security definer set search_path = public
as $$
declare request_row public.friend_requests%rowtype;
begin
  select * into request_row from public.friend_requests
  where id = request_id and status = 'pending' for update;
  if not found then raise exception 'Request is no longer pending'; end if;
  if auth.uid() <> request_row.receiver_id then
    raise exception 'Only the request receiver can accept this request';
  end if;
  if exists (select 1 from public.profiles where id in (request_row.sender_id, request_row.receiver_id) and is_coupled) then
    raise exception 'User is already connected';
  end if;
  update public.friend_requests set status = 'accepted' where id = request_id;
  update public.profiles set partner_id = request_row.receiver_id, is_coupled = true,
    relationship_date = coalesce(relationship_date, now()) where id = request_row.sender_id;
  update public.profiles set partner_id = request_row.sender_id, is_coupled = true,
    relationship_date = coalesce(relationship_date, now()) where id = request_row.receiver_id;
end;
$$;

revoke all on function public.accept_partner_request(uuid) from public;
grant execute on function public.accept_partner_request(uuid) to authenticated;
