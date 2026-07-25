-- Run with Supabase CLI before releasing the interaction UI.
alter table public.messages
  add column if not exists reactions jsonb not null default '{}'::jsonb,
  add column if not exists reply_to_id uuid references public.messages(id) on delete set null,
  add column if not exists reply_text text,
  add column if not exists reply_sender_id uuid,
  add column if not exists forwarded_from_id uuid references public.messages(id) on delete set null,
  add column if not exists pinned_at timestamptz,
  add column if not exists deleted_at timestamptz;

create index if not exists messages_conversation_pinned_idx on public.messages (conversation_id, pinned_at desc) where pinned_at is not null;

create or replace function public.toggle_message_reaction(p_message_id uuid, p_user_id uuid, p_emoji text)
returns void language plpgsql security definer set search_path = public as $$
declare current_reactions jsonb; users jsonb;
begin
  select reactions into current_reactions from messages where id = p_message_id for update;
  if current_reactions is null then current_reactions := '{}'::jsonb; end if;
  users := coalesce(current_reactions -> p_emoji, '[]'::jsonb);
  if users @> jsonb_build_array(to_jsonb(p_user_id::text)) then
    users := (select coalesce(jsonb_agg(value), '[]'::jsonb) from jsonb_array_elements(users) value where value #>> '{}' <> p_user_id::text);
  else users := users || jsonb_build_array(p_user_id::text); end if;
  update messages set reactions = case when users = '[]'::jsonb then current_reactions - p_emoji else jsonb_set(current_reactions, array[p_emoji], users, true) end where id = p_message_id;
end; $$;

