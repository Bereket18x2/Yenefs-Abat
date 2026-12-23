# Yenefs Abat · የነፍስ አባት

Yenefs Abat is a Flutter companion for Ethiopian Orthodox Tewahedo faithful. It includes prayer and penance reminders, private confession preparation, a reflection journal, Ethiopian calendar conversion, fasting periods and feast countdowns. Signed-in users can form family groups and share prayer requests. The educational AI assistant supports Amharic and English when server-side processing is approved.

Abenezer Mandefro and Bereket Elias developed the app at Finote Yared Abenet School of Jemo Medhanialem in Addis Ababa. The project is dedicated to የኔታ ዮሐንስ, teacher of the school and scholar of Degua.

## Where information goes

Confession preparation, reflections and chat history use account-prefixed device preferences. Family prayers and profiles use Firestore. Joining a family shares the user's name with its members. Sharing streak activity requires an explicit choice for that family. The backend disables Gemini processing by default. An approved deployment forwards only the current question for eligible accounts. The assistant provides general education. Personal spiritual guidance belongs with a qualified priest.

## Development and testing

Use Flutter with Dart compatible with the constraint in pubspec.yaml, Node 22, Java 21 and Firebase CLI. From the repository root:

```sh
flutter pub get --enforce-lockfile
flutter test --no-pub
npm ci --prefix functions --ignore-scripts
firebase emulators:exec --project demo-yenefs-audit --only auth,firestore "node --test functions/test/access.test.js"
```

The backend tests create synthetic Auth accounts, use local Firestore rules and stub Gemini. Launching the Flutter app uses its configured Firebase project. Use an isolated development Firebase configuration for interactive development.

## Repository

- `lib/main.dart` contains the application, calendar calculations, local storage and HTTP clients.
- `functions/index.js` implements authenticated HTTP endpoints in us-central1. POST /family accepts create, join and members actions. POST /ask accepts a messages array and returns text and remaining daily requests when processing is enabled. POST /eraseAccount queues erasure after recent authentication.
- `firestore.rules` controls profile access, membership changes and shared prayer requests.
- `public/` contains the hosting site. Mobile assets are under `assets/`.
- [Phase 1.1 privacy and lifecycle contracts](PHASE1_1.md) defines deletion, receipt lookup, invitation management, activity sharing and staging prerequisites.
- [Phase 1 production-readiness assessment](PHASE1.md) records release blockers, privacy decisions and calendar fixture sources.

[MIT License](LICENSE)
