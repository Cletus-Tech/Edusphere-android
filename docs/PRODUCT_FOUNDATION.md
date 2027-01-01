# Linkora product foundation

## Product identity

- Product: Linkora
- Owner: Cletus Tech
- Purpose: independent messaging and communication platform
- Initial clients: Android and web
- Product inspiration: familiar, low-friction messenger workflows; original Linkora design and implementation

## First release scope

1. Account registration, verification, profile and secure session handling.
2. One-to-one messaging with delivery state, reply, reactions, edit/delete and search.
3. Image, video, document and voice-note attachments.
4. Groups, membership roles, invite links and moderation controls.
5. Status/updates with audience privacy and expiry.
6. Push notifications and reliable background delivery.

Voice and video calling are a separately testable milestone after messaging reliability is established.

## Quality requirements

- Do not store passwords in plaintext.
- Enforce authorization on the server, not only in the client.
- Use established, reviewed cryptographic protocols for end-to-end encryption.
- Do not invent a cryptographic protocol.
- Minimise metadata and media exposure.
- Provide block, report, mute and abuse-response controls.
- Design for low bandwidth, resumable uploads and bounded local caching.
- Keep authentication and message delivery independent of any one product's backend quota.
- Never commit credentials, signing keys or private tokens.

## Architecture boundaries

Presentation widgets must not directly contain database credentials or provider-specific networking code. Define interfaces for identity, conversation, messaging, media, notifications and calling. Implement a provider adapter only after the backend and its free-tier/education terms have been verified.

## Current implementation status

- The approved splash and sign-in screens are locked and must not be changed without explicit owner approval.
- Supabase Auth, profile storage and session-aware routing are present.
- Direct one-to-one messaging has an initial Supabase-backed implementation, including user search, direct conversation creation, inbox listing, message send/load and realtime insert subscription.
- The primary navigation now follows the five-section wireframe structure: Chats, Updates, Communities, Calls and Profile.
- Updates, communities/groups, voice/video calling, media and voice-note handling, push notifications, and most profile/settings destinations remain incomplete. Some destinations currently show scaffold or planned-feature feedback only.
- The screen-by-screen inventory and UX rules are maintained in `docs/SCREEN_INVENTORY_AND_UX_SPEC.md`.

A navigation item or screen scaffold is not evidence that its feature is complete. Each feature must be implemented against its screen flow, backend requirements, permissions and failure states, then tested end to end.
