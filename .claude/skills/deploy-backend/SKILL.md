---
name: deploy-backend
description: Deploy Wayfolio's Firebase backend (Firestore rules, Storage rules, Auth providers) to the wayfolio-2868b project after running the rules tests against the emulators. Use when asked to deploy, ship, or publish the backend or security rules.
disable-model-invocation: true
---

# Deploy the Wayfolio backend

Wayfolio's backend is Firebase only. There are no Cloud Functions, Hosting or Data Connect.
Everything that gets deployed is set in `firebase.json` at the repo root:

| Target | Source | Deploy flag |
|---|---|---|
| Firestore security rules | `firestore.rules` | `firestore:rules` |
| Storage security rules | `storage.rules` | `storage` |
| Auth providers (email/password) | `firebase.json` → `auth.providers` | `auth` |

- Production project: `wayfolio-2868b` (the `default` alias in `.firebaserc`).
- Rules tests use the demo project `demo-wayfolio` on the emulators. They never touch production.
- The iOS app talks to the emulators (Firestore 8080, Auth 9099, Storage 9199) when it runs tests or UI tests, or when `WAYFOLIO_EMULATORS=1`. See `Wayfolio/Sync/FirebaseRemote.swift`.

Deploying changes live access control for every user, so finish each step before you start the next one.
Run all commands from the repo root unless a step says otherwise.

## 1. Preflight

```sh
firebase --version          # firebase-tools must be installed (~/.local/bin/firebase)
firebase login:list         # must show a logged-in account with access to wayfolio-2868b
git status --short          # check what is about to ship
git diff HEAD -- firestore.rules storage.rules firebase.json
```

- If you aren't logged in, ask the user to run `! firebase login`. It's interactive.
- If the rules files have uncommitted changes, show them to the user and confirm before you deploy. The deploy uploads the files on disk, not what's committed.
- If `firebase` fails with `EPERM ... ~/.cache/firebase/runtime/shell`, the standalone binary can't write its cache. Ask the user to fix the ownership of `~/.cache/firebase` (`firepit-log.txt` records this error).

## 2. Run the rules tests (required)

```sh
cd RulesTests
npm install        # only the first time, or after package.json changes
npm test           # firebase emulators:exec on demo-wayfolio + node --test rules.test.mjs
```

- `npm test` starts and stops its own Firestore and Storage emulators.
  - It fails with "port taken" when the emulators are already running (`lsof -nP -iTCP:8080 -iTCP:9199 -sTCP:LISTEN`).
  - Ask the user to stop their `firebase emulators:start` session. Don't kill it yourself.
  - Or, if both the Firestore and Storage emulators are running, test against them directly:
    `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_STORAGE_EMULATOR_HOST=127.0.0.1:9199 node --test rules.test.mjs`
- The emulators need Java.
- **Don't deploy if any test fails.** Report the failures to the user.
- If the rules changed in ways that `rules.test.mjs` doesn't cover, add tests before you deploy.

## 3. Dry run

```sh
firebase deploy --only firestore:rules,storage,auth --project wayfolio-2868b --dry-run
```

This compiles the rules on the server and catches syntax and type errors without releasing anything.

## 4. Deploy (needs the user's confirmation)

Before you run this, confirm with the user. It changes live access control.

```sh
firebase deploy --only firestore:rules,storage,auth --project wayfolio-2868b
```

- When the rules change, deploy `firestore:rules` and `storage` together.
  - `storage.rules` calls `firestore.get(...)` on `publicAdventures/*`.
  - If the user wants to deploy only part of the rules, narrow `--only`.
- The first deploy of cross-service Storage rules asks you to grant Storage permission to read Firestore. Accept it, or the Storage reads and writes that depend on it get denied.
- `firebase.json` only declares email/password. Apple Sign-In is set up in the Firebase console and the Firestore rules rely on it (`sign_in_provider == 'apple.com'`).
  - Deploying `auth` doesn't remove Apple Sign-In. If the output suggests otherwise, stop and tell the user.
- There's no `firestore.indexes.json`. The app's only filtered query is a single-field `whereField("creatorId", ...)`, which needs no composite index. If you add a composite query, add an indexes file and the `firestore:indexes` target.

## 5. Verify and report

- Check that the deploy output ends with `Deploy complete!` and that both rulesets show `released`.
- Optional: in the Firebase console, check the newest release under Firestore → Rules and Storage → Rules.
- Tell the user:
  - the commit that was deployed (`git rev-parse --short HEAD`)
  - whether the working tree had uncommitted rule changes
  - the test result
  - the targets that were deployed

## Rollback

Firebase keeps the history of rules releases. To roll back, either:

- check out the previous rules files and deploy them: `git checkout <good-commit> -- firestore.rules storage.rules`, then step 4, or
- restore an earlier release from the Rules history in the Firebase console.
