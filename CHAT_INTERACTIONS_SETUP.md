# SoulSync chat interactions

This upgrade replaces the basic composer with a production-oriented interaction layer:

- Complete Unicode emoji keyboard powered by `emoji_picker_flutter`: category navigation, recents, search, flags, symbols, objects, and all supported Unicode emoji.
- A dedicated media-tray seam for future GIF and sticker providers.
- Animated long-press action overlay: reactions, reply, forward, copy, pin/unpin, delete (sender-only UI), and more.
- Realtime reaction bubbles, with per-emoji user lists and counts.
- Reply preview in the composer and quoted reply references in sent messages.
- Multi-chat forward selector, forwarded marker, in-chat pinned-message banner, and soft delete.

## One-time Supabase deployment

Apply `supabase/migrations/20260725_message_interactions.sql` with the Supabase CLI or SQL Editor before releasing the app. It adds interaction columns and an atomic `toggle_message_reaction` RPC, so concurrent reactions do not overwrite each other.

Your existing RLS policy must only permit a message sender to update/delete their own messages. The UI also only exposes Delete for sent messages; keep the RLS rule as the authoritative protection.

## Run locally

```powershell
flutter pub get
flutter analyze
flutter run
```

The code deliberately keeps message interaction state in Supabase rather than a local demo store; existing message streams therefore update reaction and pin state in real time.

