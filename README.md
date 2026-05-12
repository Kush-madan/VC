# Volunteer Connect

A community service app that connects volunteers with local opportunities, tracks hours, and lets the community share experiences.

---

## Setup

**Prerequisites:** Flutter 3.41+ · Dart 3.11+ · Android Studio or VS Code

```bash
# Install dependencies
flutter pub get

# Run in local/demo mode (no Firebase needed)
flutter run
```

**VolunteerSync AI (Groq API) — optional:**
1. Get a free API key at console.groq.com
2. Run with the key via `--dart-define`:
   ```bash
   flutter run --dart-define=GROQ_API_KEY=your_key_here
   ```
3. Without a key the feature runs in demo mode with realistic mock teams.

**Firebase mode** (optional):
1. Create a Firebase project at console.firebase.google.com
2. Run `flutterfire configure` to generate `firebase_options.dart`
3. In `lib/core/app_config.dart` set `kUseFirebase = true`
4. `flutter run`

**Build APK:**
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

---

## Features

### Core
| Feature | Description |
|---|---|
| Browse Opportunities | Search by keyword + filter by category; responsive 1-col / 2-col grid |
| Register / Cancel | One-tap signup with live spot counter and confirmation snackbar |
| My Hours | Dashboard with stats (total hours, events, level), hours log, upcoming events |
| Community Stories | Share volunteer experiences; animated like button |
| Profile | Edit name/email, streak badge, offline mode toggle |

### Extensions
| Feature | Detail |
|---|---|
| **Cause Compass** | 4-question onboarding quiz that saves interest tags and personalises the home feed |
| **Match Score Engine** | Scores each opportunity 0-100 based on category match, availability, urgency, and commitment |
| **Data Visualisation** | Custom `CustomPainter` bar chart showing volunteer hours per week with insight text |
| **Contact Organiser** | Bottom sheet to draft a message to the event organiser with input validation |
| **VolunteerSync AI** | AI-powered balanced volunteer team generation using Groq Llama models |

### VolunteerSync AI — Deep Dive
| Aspect | Description |
|---|---|
| **Model** | `llama-3.3-70b-versatile` via Groq API |
| **Team formation** | AI assigns Leader / Communication / Technical / Coordinator roles, balancing experience and interests |
| **Compatibility score** | Blended score: 70% AI-generated + 30% local heuristic (leadership, experience balance, interest overlap, availability) |
| **Offline / demo mode** | Runs with realistic mock teams when `GROQ_API_KEY` is not set — no API key required to explore the feature |
| **Architecture** | Clean separation: `GroqService` (API) · `TeamFormationService` (data + heuristics) · `TeamFormationProvider` (state) · `TeamCard` (UI) |
| **Animations** | Staggered card entrance, animated progress bar, pulsing "Analysing Volunteers…" banner, skeleton loading |

### Edge cases handled
- Empty states with contextual CTAs on every list (opportunities, hours log, stories, registrations)
- Offline banner (animated) with demo toggle on the Profile screen
- Form validation: all dialogs block submission until fields are valid (length, format, range)
- Full-opportunity lockout on the sign-up button

---

## Architecture

```
lib/
├── core/
│   ├── app_config.dart          # kUseFirebase toggle
│   ├── match_score_engine.dart  # Recommendation / scoring logic (DoD #5)
│   └── theme/app_theme.dart     # Design system: colours, typography, spacing
├── data/repositories/
│   ├── auth_repository.dart     # Firebase Auth + Firestore user doc
│   └── firestore_repository.dart
├── models/                      # Plain Dart data classes
│   ├── volunteer_team.dart      # VolunteerTeam + TeamMember models
│   └── team_member_role.dart    # TeamMemberRole enum with display helpers
├── providers/                   # ChangeNotifier state (UI business logic boundary)
│   ├── opportunity_provider.dart
│   ├── user_provider.dart
│   ├── experience_provider.dart
│   └── team_formation_provider.dart  # VolunteerSync AI state
├── screens/                     # One file per screen
│   └── ai_team_screen.dart      # VolunteerSync AI screen
├── services/
│   ├── connectivity_service.dart
│   ├── groq_service.dart        # Groq API integration (llama-3.3-70b-versatile)
│   └── team_formation_service.dart  # Scoring heuristics + demo data
└── widgets/                     # Reusable components
    ├── vc_card.dart             # DoD #2 reusable widget
    ├── vc_button.dart           # DoD #2 reusable widget
    ├── vc_empty_state.dart      # DoD #2 reusable widget
    ├── hours_chart.dart         # CustomPainter bar chart (DoD #6)
    ├── team_card.dart           # Animated team card (VolunteerSync AI)
    └── offline_banner.dart
```

**State management:** Provider pattern — `ChangeNotifier` providers hold all mutable state; screens read via `context.watch` / `context.read`. No business logic in widgets.

**Firebase separation:** All Firebase calls are isolated in `data/repositories/`. The rest of the app is Firebase-unaware and runs fully offline in demo mode.

---

## Micro-interactions

| Interaction | Implementation |
|---|---|
| Card entrance | Staggered `FadeTransition + SlideTransition` with `Interval` offsets |
| Screen transition | Custom `PageRouteBuilder` fade + slide |
| Emoji hero | `Hero(tag: 'emoji_$id')` between list card and detail header |
| Like button | `TweenSequence` scale 1.0 to 1.4 to 1.0 via `AnimationController` |

---

## Tests

```bash
flutter test        # 19 tests across 4 groups
```

- **OpportunityProvider** — search filtering, category filtering, register/full guard
- **UserProvider** — hours logging, registration toggle, compass tags, profile update
- **VCEmptyState** — renders icon/title/subtitle, shows/hides action button
- **VCCard** — renders child, fires `onTap`, omits `InkWell` when no tap handler

---

## AI Disclosure

GitHub Copilot and Claude (Anthropic) were used as coding assistants during development.

All architectural decisions, feature design, UI layout, colour palette, and widget structure were authored by the developer. AI was used to:
- Accelerate boilerplate (provider setup, form dialogs, Firestore queries)
- Suggest Flutter API usage (e.g. `TweenSequence`, `CustomPainter`, `LayoutBuilder`)
- Identify and fix linting warnings

The Cause Compass concept, Match Score Engine algorithm, hours chart insight logic, and overall app identity were conceived independently.
