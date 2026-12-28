# Period Tracker 🩸💗

A private, on-device cycle tracker built with Flutter. Meet **Dot**, the droplet
mascot who changes expression with your cycle phase.

## Features
- Onboarding, then a *Today* screen with phase, countdown ring and cycle timeline
- Calendar with logged periods, predictions, fertile window and ovulation
- Mood, symptom and note logging (chips + emoji)
- Insights: averages, regularity, cycle-length chart, history, top symptoms
- Predictions learn from your own history
- Light / dark / system themes
- Undo for period changes, backup & restore (copy/paste), real "delete all data"
- All data stays on the device (`shared_preferences`); old v1 data is migrated

## Structure
```
lib/
  main.dart            app entry
  models/              DayLog, mood/symptom options
  services/            CycleStore (state + predictions), storage
  theme/               palette + Material 3 themes
  utils/               date-only helpers
  widgets/             Mascot (CustomPainter), AppCard, log sheet ...
  screens/             onboarding, overview, calendar, insights, settings
test/                  unit tests for the cycle maths + widget smoke tests
```

## Run
```
flutter pub get
flutter test
flutter run -d chrome     # or any connected device
```

Predictions are estimates, not medical advice, and not contraception.
