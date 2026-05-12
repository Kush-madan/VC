# Volunteer Connect — Viva Notes

This document explains the entire app so you can answer viva questions confidently. It focuses on purpose, architecture, flows, and where things live.

---

## 1) What the app is

Volunteer Connect is a community service app that helps volunteers discover events, register, track hours, message organizers, and share experiences. It supports two modes:

- **Firebase mode** (`kUseFirebase = true`): Full backend — Firebase Auth + Firestore. All data is persisted in the cloud and synced in real time.
- **Local/Demo mode** (`kUseFirebase = false`): Fully offline with in-memory seed data + SharedPreferences.

Key idea: **UI stays identical in both modes**; data sources switch based on a single flag in `lib/core/app_config.dart`.

---

## 2) Core architecture (high-level)

- **Presentation layer**: `screens/` and `widgets/`
- **State management layer**: `providers/` (ChangeNotifier + Provider)
- **Data/repository layer**: `data/repositories/FirestoreRepository` — the only place that talks to Firestore
- **Domain logic**: `core/` (match scoring, config, theme)
- **Services**: `services/` (AI, team formation, nonprofit API, connectivity)
- **Models**: `models/` (plain Dart data classes with `toMap()`/`fromMap()`)

Separation of concerns:
- Widgets are UI-only — no business logic.
- Providers own mutable state and business logic.
- `FirestoreRepository` is the only class that imports `cloud_firestore`.

---

## 3) Entry point and app shell

- **File**: `lib/main.dart`
- Initializes Flutter + Firebase.
- Creates a single `FirestoreRepository` instance and passes it to all providers via `MultiProvider`.
- Preloads user state with `UserProvider.loadFromPrefs()` before the first frame.
- Two auth gates:
  - `_FirebaseAuthGate`: listens to `FirebaseAuth.authStateChanges()`; wires providers to the signed-in user.
  - `_LocalGate`: for demo/admin login (no Firebase Auth); uses SharedPreferences only.
- `MainShell` — bottom navigation bar:
  - Explore | My Hours | Stories | Messages | Profile
  - Admin only: Approvals tab (shown when `isAdmin = true`)

---

## 4) Firestore data model

All persistent data lives in Firestore. Structure:

```
opportunities/          {id}  → Opportunity fields
experiences/            {id}  → Experience fields + likedBy[]
conversations/          {id}  → participantEmail, lastUpdated
  └─ messages/          {id}  → sender, text, timestamp
hourRequests/           {id}  → volunteerEmail, volunteerUid, status, hoursRequested, approvedHours
users/                  {uid}
  ├─ compassTags, bonusPoints, hasSharedStory, maxStoryLikes, compassDone
  ├─ hours/             {docId} → opportunityId, hours, date
  ├─ registrations/     {opportunityId}
  └─ eventRegistrations/{opportunityId} → volunteer profile snapshot
```

Key design decisions:
- **No `orderBy` in any Firestore query** — avoids composite index requirement. All sorting is done client-side after the snapshot arrives.
- **`likedBy` array** on experiences — stores emails so each user's like state is tracked individually.
- **`volunteerUid`** on `HourRequest` — used when admin approves to write hours directly into `users/{uid}/hours/`.

---

## 5) Feature integration (how features connect)

- **Cause Compass tags** (onboarding) → used by **Match Score Engine** to rank opportunities.
- **Register for event** → writes to `users/{uid}/registrations/` and `users/{uid}/eventRegistrations/`; increments `registeredCount` on the opportunity.
- **Submit hours** → creates `HourRequest` in `hourRequests/` collection with `status: pending`.
- **Admin approves hours** → updates `HourRequest` status to `approved`, writes entry to `users/{uid}/hours/`; volunteer sees total update in real time.
- **Contact organizer** → creates conversation in Firestore → `Inbox` shows it → opens `ConversationScreen`.
- **Share a story** → writes to `experiences/` collection; stream updates feed for all users instantly.
- **Offline toggle** → shows `OfflineBanner`; blocks messaging.

---

## 6) Screens (what each one does)

### Main navigation screens

1. **Home (Explore)**: Browse opportunities, search/filter by category/difficulty, see personalized recommendations via Match Score Engine.
2. **My Hours**: Stats dashboard (total hours, events, points), weekly bar chart, registered events with countdown, hour submission status, full hours log.
3. **Experiences (Stories)**: Community story feed sorted by date; like/unlike with per-user tracking; post new experience.
4. **Inbox**: Conversations with organizers; unread indicators; sorted by last message time.
5. **Profile**: User info, badges, streaks, rank progress, offline toggle, sign out.
6. **Admin Approvals** (admin only): Pending/approved/rejected requests list; approve with optional hour override; reject with reason.

### Supporting screens

- **Opportunity Detail**: Full event info, register/cancel, AI team generation, FAQ bot, contact organizer button.
- **Cause Compass**: Multi-step onboarding — welcome → features → cause selection → saved to Firestore.
- **Conversation**: Chat UI with AI-generated organizer replies and volunteer suggestion chips.
- **AI Team**: Generates balanced volunteer teams; names drawn from approved list.
- **Auth screens**: Firebase login/signup + local welcome screen for demo.

---

## 7) Providers (state + business logic)

### `UserProvider`
- Central user state: name, email, admin flag, compass tags, points, streaks, rank.
- `setFirebaseUser(uid, repo, {email})` — subscribes to two Firestore streams:
  - `userProfileStream(uid)` → syncs bonusPoints, hasSharedStory, compassDone etc.
  - `hoursStream(uid)` → real-time total hours update whenever admin approves.
- `signOut()` cancels both stream subscriptions and clears all state.
- Non-Firestore fields (name, compassTags) still persist via SharedPreferences.

### `OpportunityProvider`
- Streams from `opportunities/` collection in Firestore (39 seeded opportunities).
- Seeding done once via `seedOpportunitiesIfEmpty()` — checks `limit(1).get()` before writing.
- `recommended()` — sorted by Match Score Engine using user's Cause Compass tags.

### `ExperienceProvider`
- Always initializes with local seed first (never blank screen during Firestore load).
- `setCurrentUser(email)` — restarts stream with user's email so `likedByMe` is correct.
- `onError` fallback to local seed if Firestore fails.

### `MessageProvider`
- `setUser(email)` — starts `conversationsStream(email)` from Firestore.
- Per-conversation `_msgSubs` map — each open chat subscribes to its own messages stream.
- AI replies are persisted to Firestore (not ephemeral).

### `HourRequestProvider`
- Constructor calls `_listenAll(repo)` immediately (fetches all requests — needed for admin).
- After login, `_FirebaseAuthGate` calls:
  - `listenAll()` for admin — sees every volunteer's requests.
  - `listenForUser(email)` for regular users — sees only their own.
- `submitRequest(...)` takes `volunteerUid` so approval can write back to correct user.
- `approve(id, ...)` calls `repo.approveHourRequest()` which atomically updates status + writes hours subcollection.

### `ExperienceProvider`, `NonprofitProvider`, `RegistrationProvider`
- Experiences: feed + likes. Nonprofits: ProPublica API. Registrations: per-event attendee list.

---

## 8) Models (data structures)

All models have `toMap()` and `fromMap(Map, docId)` for Firestore serialization.

- **Opportunity**: title, category, date, spots, points, difficulty, tags, `registeredCount`.
- **Message + Conversation**: chat threads; `participantEmail` for Firestore query; `lastUpdated` for sorting.
- **VolunteerHour**: logged entry — opportunityId, date, hours, notes.
- **HourRequest**: submission with `status` enum (pending/approved/rejected), `volunteerUid`, `approvedHours`, `adminNote`, `processedAt`. `imagePath` is local-only (excluded from `toMap()`).
- **Experience**: story with `likedBy` (List of emails) and `likes` count.
- **VolunteerTeam + VolunteerMember**: AI-generated team result.
- **NonprofitOrg**: ProPublica API result.

---

## 9) Core logic

### Cause Compass (onboarding)
- Multi-page carousel: welcome → features → cause selection.
- Selected tags saved to `UserProvider` and Firestore (`users/{uid}.compassTags`).
- Skipping compass also sets `compassDone = true`.

### Match Score Engine (`lib/core/match_score_engine.dart`)
Scores each opportunity 0–100 across 7 factors:
1. Category match with user's compass tags
2. Multi-tag bonus
3. Availability fit
4. Timing urgency
5. Difficulty alignment
6. Commitment fit
7. Popularity signal

### Hours chart
- Custom painter (`HoursBarChart`) — weekly grouped bars.
- Trend chip (up/down arrow) + AI-generated insight text.

---

## 10) Messaging flow (Contact organizer)

1. User opens Opportunity Detail.
2. Taps **Contact Organizer** → bottom sheet with message input.
3. Validation: not empty, length ≥ 10 chars.
4. `MessageProvider.startOrGetConversation()` — finds existing or creates new `Conversation` in Firestore.
5. Opens `ConversationScreen` — real-time message stream.
6. AI organizer reply generated asynchronously and persisted to Firestore.

---

## 11) Hour submission and approval flow

### Volunteer side (My Hours screen)
1. Registered event becomes "past" → **Submit Completion for Approval** button appears.
2. Taps → bottom sheet: hours, notes, optional image, certificate description.
3. `HourRequestProvider.submitRequest()` writes `HourRequest` to `hourRequests/` with `status: pending` and `volunteerUid`.
4. Card immediately shows amber **"Pending admin review"** status chip.
5. **My Submissions** section below lists all submitted requests with color-coded status.

### Admin side (Approvals screen)
1. `allHourRequestsStream()` shows all pending requests in real time.
2. Admin taps Approve → optionally overrides hours → enters note.
3. `repo.approveHourRequest(id, hours, note, volunteerUid)`:
   - Updates `hourRequests/{id}` status to `approved`.
   - Writes entry to `users/{volunteerUid}/hours/`.
4. Volunteer's `hoursStream` fires → `UserProvider` total hours update instantly.
5. Card on volunteer's screen turns green: **"Approved · X.Xh granted"**.

---

## 12) Firebase vs local mode

| Feature | Firebase mode | Local mode |
|---|---|---|
| Auth | Firebase Auth | SharedPreferences |
| Opportunities | Firestore stream | In-memory seed |
| Experiences | Firestore stream | In-memory seed |
| Messages | Firestore subcollections | In-memory |
| Hour requests | Firestore collection | In-memory list |
| Hours log | Firestore subcollection | UserProvider list |
| User profile | Firestore doc + SharedPrefs | SharedPreferences only |

Admin login is **always local** (not Firebase Auth) — credentials checked against hardcoded list in `UserProvider.adminLoginWith()`.

---

## 13) AI services

- **Organizer reply** (`AiService.generateOrganizerReply()`): responds to volunteer messages as the event organizer.
- **Volunteer suggestions** (`AiService.generateVolunteerSuggestions()`): quick-reply chips in chat.
- **Team formation** (`TeamFormationService`): splits registered volunteers into balanced teams by skills and availability. Names drawn from approved pool only: Kush, Jai, Kartavya, Mohak, Meow, Himanshu, Rana, Kushagra, Shubh, Noya.
- **FAQ bot**: opportunity-specific Q&A in detail screen.

All AI calls have graceful fallbacks if API key is missing or network fails.

---

## 14) Design system

- Unified colors, typography, spacing, radii in `AppTheme` (`lib/core/theme/app_theme.dart`).
- Gradient helpers: `AppTheme.primaryGradient`, `AppTheme.categoryGrad(category)`.
- Shadow helpers: `AppTheme.coloredShadow(color, alpha)`.
- Reusable components: `VCCard`, `VCButton`, `VCEmptyState`, `VCStat`, `VCBlobBg`.
- Charts: `HoursBarChart`, `VCDonutChart`, `VCOrgChart`, `TeamCard`.

---

## 15) Edge cases handled

- Empty list states for opportunities, hours, messages (custom `VCEmptyState` widget).
- Full event lockout — register button disabled when `registeredCount >= capacity`.
- Offline mode blocks messaging and shows persistent `OfflineBanner`.
- Form validation in: sign in, sign up, message organizer, hour submission.
- Experiences screen never goes blank — initializes with local seed before Firestore loads.
- `authorName[0]` crash guarded — shows `?` avatar if name is empty.
- Admin hour request view: `listenAll()` replaces `listenForUser()` so admin sees every volunteer's requests.
- `volunteerUid` passed on every hour submission so approval can write to correct user's subcollection.

---

## 16) Common viva questions (and quick answers)

**Why Provider over Bloc/Riverpod?**
Simple, lightweight, fits ChangeNotifier pattern. No boilerplate. Easy to explain and trace.

**How is Firebase isolated?**
Only `FirestoreRepository` imports `cloud_firestore`. Providers receive a repository instance via constructor injection. Swap the repo and the rest of the app is unchanged.

**How do you sort Firestore results without `orderBy`?**
All queries use `.snapshots()` with no `orderBy` to avoid requiring composite indexes. Sorting is done client-side on the list before returning from the stream.

**How do you personalize recommendations?**
Cause Compass tags + 7-factor Match Score Engine. Each opportunity gets a score 0–100.

**How does approved-hours update flow without polling?**
`UserProvider.setFirebaseUser()` subscribes to `hoursStream(uid)`. When admin approval writes to `users/{uid}/hours/`, the stream fires and `totalHours` updates instantly.

**How do you ensure UI consistency?**
Central `AppTheme` + reusable widget library. Every screen uses the same cards, colors, and spacing.

**How do you handle offline use?**
`ConnectivityService` + local seed data + SharedPreferences fallback. Firebase mode gracefully falls back to cached state.

**Where is business logic?**
In providers and core services (`MatchScoreEngine`, `TeamFormationService`, `AiService`). Never in widgets.

**What's the admin login mechanism?**
Local only — `UserProvider.adminLoginWith()` checks credentials against a hardcoded admin list stored in SharedPreferences/config. No Firebase Auth involved for admin.

---

## 17) Folder structure

```
lib/
├── main.dart                    # App entry, MultiProvider setup, auth gates
├── core/
│   ├── app_config.dart          # kUseFirebase flag
│   ├── match_score_engine.dart  # Opportunity scoring
│   └── theme/app_theme.dart     # Design system
├── data/repositories/
│   └── firestore_repository.dart  # All Firestore reads/writes
├── models/                      # Data classes with toMap/fromMap
├── providers/                   # State + business logic
├── scripts/
│   └── seed_opportunities.dart  # One-time Firestore seeder
├── services/                    # AI, team formation, nonprofit API
├── screens/                     # UI screens
└── widgets/                     # Reusable UI components
```

---

## 18) How to explain the app in one line

"Volunteer Connect helps people discover and register for volunteer events, track hours, message organizers, and share experiences — with smart AI-powered recommendations, real-time Firebase sync, and an admin approval workflow."
