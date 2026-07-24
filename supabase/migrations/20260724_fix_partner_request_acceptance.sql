-- Complete the partner-request acceptance transaction and make the rows used
-- by the Flutter realtime streams readable by their members.
-- Run after 20260724_connect_partner.sql.

create unique index if not exists connections_user_pair_unique
  on public.connections (least(user1_id, user2_id), greatest(user1_id, user2_id));

alter table public.connections enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;

do $$ begin
  alter publication supabase_realtime add table public.connections;
exception when duplicate_object then null;
end $$;

do $$ begin
  alter publication supabase_realtime add table public.conversations;
exception when duplicate_object then null;
end $$;

do $$ begin
  alter publication supabase_realtime add table public.conversation_members;
exception when duplicate_object then null;
end $$;

drop policy if exists "Users can read their connections" on public.connections;
create policy "Users can read their connections" on public.connections
  for select to authenticated
  using (auth.uid() = user1_id or auth.uid() = user2_id);

drop policy if exists "Users can read their conversation memberships" on public.conversation_members;
create policy "Users can read their conversation memberships" on public.conversation_members
  for select to authenticated
  using (
    exists (
      select 1
      from public.conversation_members own_membership
      where own_membership.conversation_id = conversation_members.conversation_id
        and own_membership.user_id = auth.uid()
    )
  );

drop policy if exists "Users can read their conversations" on public.conversations;
create policy "Users can read their conversations" on public.conversations
  for select to authenticated
  using (
    exists (
      select 1
      from public.conversation_members
      where conversation_members.conversation_id = conversations.id
        and conversation_members.user_id = auth.uid()
    )
  );

-- The previous migration declared this RPC as returns void. PostgreSQL does
-- not allow CREATE OR REPLACE to change a function's return type.
drop function if exists public.accept_partner_request(uuid);

create or replace function public.accept_partner_request(request_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  request_row public.friend_requests%rowtype;
  new_conversation_id uuid;
  new_connection_id uuid;
  accepted_at timestamptz := now();
begin
  select * into request_row
  from public.friend_requests
  where id = request_id and status = 'pending'
  for update;

  if not found then
    raise exception 'Request is no longer pending';
  end if;
  if auth.uid() <> request_row.receiver_id then
    raise exception 'Only the request receiver can accept this request';
  end if;
  if exists (
    select 1 from public.profiles
    where id in (request_row.sender_id, request_row.receiver_id)
      and is_coupled
  ) then
    raise exception 'User is already connected';
  end if;

  update public.friend_requests
  set status = 'accepted'
  where id = request_id;

  update public.profiles
  set partner_id = request_row.receiver_id,
      is_coupled = true,
      relationship_date = coalesce(relationship_date, accepted_at)
  where id = request_row.sender_id;

  update public.profiles
  set partner_id = request_row.sender_id,
      is_coupled = true,
      relationship_date = coalesce(relationship_date, accepted_at)
  where id = request_row.receiver_id;

  insert into public.conversations default values
  returning id into new_conversation_id;

  insert into public.conversation_members (conversation_id, user_id)
  values
    (new_conversation_id, request_row.sender_id),
    (new_conversation_id, request_row.receiver_id);

  insert into public.connections (
    user1_id, user2_id, conversation_id, last_message, last_message_time,
    last_message_sender_id, unread_counts, is_pinned, is_muted, is_archived
  ) values (
    request_row.sender_id, request_row.receiver_id, new_conversation_id, '', null,
    null, jsonb_build_object(request_row.sender_id::text, 0, request_row.receiver_id::text, 0),
    false, false, false
  ) returning id into new_connection_id;

  return jsonb_build_object(
    'request_id', request_row.id,
    'conversation_id', new_conversation_id,
    'connection_id', new_connection_id
  );
end;
$$;

revoke all on function public.accept_partner_request(uuid) from public;
grant execute on function public.accept_partner_request(uuid) to authenticated;

-- Repair requests accepted by the old RPC. Those rows already made both
-- profiles appear coupled, but did not create the records ChatListScreen
-- needs. Only repair pairs whose profiles still point at each other, so an
-- unrelated older accepted request cannot create a second relationship.
do $$
declare
  accepted_request record;
  repaired_conversation_id uuid;
begin
  for accepted_request in
    select fr.sender_id, fr.receiver_id
    from public.friend_requests fr
    join public.profiles sender on sender.id = fr.sender_id
    join public.profiles receiver on receiver.id = fr.receiver_id
    where fr.status = 'accepted'
      and sender.partner_id = fr.receiver_id
      and receiver.partner_id = fr.sender_id
      and not exists (
        select 1
        from public.connections c
        where (c.user1_id = fr.sender_id and c.user2_id = fr.receiver_id)
           or (c.user1_id = fr.receiver_id and c.user2_id = fr.sender_id)
      )
  loop
    insert into public.conversations default values
    returning id into repaired_conversation_id;

    insert into public.conversation_members (conversation_id, user_id)
    values
      (repaired_conversation_id, accepted_request.sender_id),
      (repaired_conversation_id, accepted_request.receiver_id);

    insert into public.connections (
      user1_id, user2_id, conversation_id, last_message, last_message_time,
      last_message_sender_id, unread_counts, is_pinned, is_muted, is_archived
    ) values (
      accepted_request.sender_id, accepted_request.receiver_id,
      repaired_conversation_id, '', null, null,
      jsonb_build_object(
        accepted_request.sender_id::text, 0,
        accepted_request.receiver_id::text, 0
      ),
      false, false, false
    );
  end loop;
end;
$$;
