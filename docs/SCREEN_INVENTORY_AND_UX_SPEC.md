# Linkora screen map and interaction specification

This document is the product-wide source of truth for Linkora's screen inventory. It follows the supplied grayscale Android wireframe sheets for screen composition and navigation. The grayscale sheets describe structure only: the approved Linkora navy-led colour identity remains unchanged for the final UI.

## Global navigation

The five primary destinations are, in order: Chats, Updates, Communities, Calls and Profile. Each destination has its own screen family. Detail screens open from the relevant destination and provide a clear back path. The Android status and system navigation areas must remain respected.

## Screen inventory

### 1. Identity and onboarding
- Existing splash screen: approved and locked; do not modify.
- Existing sign-in screen: approved and locked; do not modify.
- Welcome screen.
- Create account: full name, username, email, optional phone number, password, confirm password, terms acceptance and validation.
- Email verification and resend/change-email states.
- Forgot-password request.
- Password reset.
- Profile setup and optional profile photo.
- Contacts permission explanation, allow and skip paths.

### 2. Chats and one-to-one messaging
- Chats dashboard with search, conversation list, unread indicators, last-message preview and new-chat action.
- Find people with username/name search and appropriate no-result/loading/error states.
- Individual conversation with message history, composer and attachment entry.
- Message actions: reply, copy, forward, react, edit, delete and message information.
- Attachment chooser: camera, gallery, document and audio.
- Image/video preview and upload progress, retry and cancel.
- Document preview/download states.
- Voice-note recording, cancel, preview and send.
- Conversation media gallery.
- Chat details, participant profile, mute, block and clear/export actions.
- Search within conversation.
- Archived chats and unarchive action.

### 3. Updates and status
- Updates dashboard with My Status, recent, viewed and muted updates.
- Create text status with background/style, text formatting, emoji, audience and publish.
- Create image status with crop, rotate, text, stickers/drawing, caption and audience.
- Create video status with preview, trim, caption and audience.
- Status viewer with progress, pause/resume, previous/next, reply and viewer list where permitted.
- Status privacy: contacts, contacts except selected people, and only share with selected people.
- Status expiry and delete confirmation.

### 4. Communities and groups
- Communities dashboard and discovery/empty state.
- Create community.
- Community details, announcement group and linked groups.
- Group creation and participant selection.
- Group conversation.
- Group information and participant list.
- Participant profile and role assignment.
- Admin/member permissions, invite links, join requests and moderation.
- Leave group, remove participant and delete group confirmations.

### 5. Voice and video calls
- Incoming voice call.
- Outgoing voice call.
- Active voice call: mute, speaker/audio output, keypad, add call and end call.
- Incoming video call.
- Active video call: microphone, camera on/off, camera switch, speaker and end call.
- Call history.
- Call details, call again and missed/declined states.
- Permission-denied, network interruption and reconnecting states.

### 6. Profile and account
- My profile.
- Edit profile: photo, full name, username, bio and optional phone number.
- Account settings.
- Email management.
- Phone management.
- Password and two-step verification.
- Login activity and active sessions.
- Security alerts.
- Privacy settings: last seen/online, profile photo, about, read receipts, blocked contacts, group invites and live location sharing.
- Blocked contacts list and unblock confirmation.

### 7. Settings, data and support
- Notification settings: message, group, reaction and call alerts; sound, vibration, preview and DND.
- Chat settings: theme, wallpaper, font size, enter-to-send, media visibility, backup and export/clear history.
- Appearance: light, dark and system theme, text size, compact mode, avatars, animation and contrast.
- Storage and data: usage, large files, downloads, auto-download, network statistics and low-data mode.
- Linked devices: link new device, list sessions, last active and revoke/logout.
- Help and support: search, FAQs, contact support and report a problem.
- About Linkora: version, ownership, legal links, acknowledgements and open-source notices.
- Sign-out confirmation.

## Shared interaction and system states
Every screen that loads remote data must define loading, populated, empty, no-results, offline, retry and failure states. Every write action must define disabled/in-progress/success/failure feedback. Destructive actions require a confirmation step. Permission-dependent features must explain the permission and provide a recoverable denied state. Forms must show field-level validation and preserve entered values when safe to do so.

## Design and prototype rules
1. Start with grayscale low-fidelity wireframes using the screen inventory above.
2. Give each screen its own frame and name; do not combine unrelated screens into one generic placeholder.
3. Map all primary, secondary, back, cancel, confirmation and error transitions.
4. Create clickable prototypes for the key journeys: registration/sign-in, find person/start chat, send/receive message, create/view status, create/manage group, place/receive call, edit profile and privacy settings.
5. Keep the established Linkora colour direction for high-fidelity design. Do not reinterpret the wireframe grayscale as a new colour palette.
6. Keep the approved splash and sign-in screens unchanged.
7. Mark any screen that is only a prototype or placeholder as such. Do not describe a feature as complete until its real backend, permissions and end-to-end behaviour have been implemented and tested.

## Delivery order
- Foundation: five-section navigation, reusable screen scaffolding, responsive Android/web layout and shared states.
- Messaging: complete direct-chat journeys and message controls.
- Updates: text/image/video status creation, viewing, privacy and expiry.
- Communities and groups: creation, membership, roles, announcements and moderation.
- Calls: incoming/outgoing/active voice and video, history and failure handling.
- Profile and settings: account, privacy, security, notifications, appearance, storage, linked devices and support.
- Final pass: accessibility, low-data performance, security review, complete clickable prototype and end-to-end tests.

## Current implementation note
The five-section navigation has been aligned with the wireframe structure. Direct messaging has an initial Supabase-backed implementation. Updates, communities, calling, and most profile/settings destinations are still scaffolds; their presence in navigation does not mean those features are complete.
