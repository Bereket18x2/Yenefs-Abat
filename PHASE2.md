# Phase 2 platform report

Branch feature/phase-2-backend-platform includes integration 9fa817b and the existing release fixes bd80b7d. Draft PR #5 coordinates the platform file changes with the integration work.

Core records open after the original splash without mandatory registration. Cloud sign-in is available from Settings, Family and Senay. Guest records remain in their own encrypted namespace and are never silently reassigned to a cloud account. Optional device biometrics, app PIN, app password and no additional lock are available in Settings. Device-owner authentication provides credential recovery. PIN/password verifiers use salted PBKDF2 and persisted retry delays. Secure storage failure keeps the lock closed. Actual biometric hardware needs personal-device verification.

Both configured Functions URLs returned HTTP 404 during read-only checks. Deployment inventory access failed. The client now distinguishes missing service, session, verification, invitation and rate-limit errors. Senay retains the question for retry and uses bilingual messages. Live Gemini remains disabled pending provider audience eligibility and privacy decisions. No staging project is authorized. The staging alias and FIREBASE_ENV=staging require platform-specific STAGING_FIREBASE_API_KEY, STAGING_FIREBASE_APP_ID and STAGING_FIREBASE_SENDER_ID. These must belong to the proposed yenefs-abat-staging project. No project was created or deployed.

iOS reminders use a bundled PCM WAV conversion of the existing bell, device IANA time zone, calendar-day recurrence and neutral private reminder text. The macOS workflow builds simulator and arm64 device binaries, packages an unsigned IPA and runs a synthetic foreground/background delivery probe. Personal installation requires signing. Physical-device Focus settings, silent mode, locked-screen delivery, travel between time zones and biometric recovery require device checks.

The floating overlay and its toggle were removed. The Home Senay card and assistant remain.

Initial verification passed 28 Flutter tests, including all calendar fixtures, and backend GitHub CI. The local backend attempt failed because the Firestore process was unreachable on port 18681. The clean CI emulator run supplies backend verification. The initial macOS compile and unsigned IPA packaging passed. Final workflow results are attached to PR #5.

