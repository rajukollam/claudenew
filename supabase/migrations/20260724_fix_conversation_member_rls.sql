-- The previous conversation_members SELECT policy selected from the same
-- table in its USING clause, which causes PostgreSQL RLS recursion. A user
-- only needs to read their own membership to prove access to a conversation.

drop policy if exists "Users can read their conversation memberships"
  on public.conversation_members;

create policy "Users can read their own conversation memberships"
  on public.conversation_members
  for select to authenticated
  using (auth.uid() = user_id);

drop policy if exists "Users can read their conversations" on public.conversations;

create policy "Users can read their conversations"
  on public.conversations
  for select to authenticated
  using (
    exists (
      select 1
      from public.conversation_members
      where conversation_members.conversation_id = conversations.id
        and conversation_members.user_id = auth.uid()
    )
  );
