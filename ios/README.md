# Amoor (Training Log) — native iOS development

This is a separate SwiftUI application targeting iOS 26+, not a web view. The existing
web application and its cloud data are independent of this development branch.

## Run on your Mac

With Xcode 26 or newer, install XcodeGen and generate the project:

```sh
git clone https://github.com/tmargary/training-log.git
cd training-log
git switch ios-native
brew install xcodegen
cd ios
xcodegen generate
open TrainingLog.xcodeproj
```

Select an iPhone simulator and Run. To run on a physical iPhone, add your Apple
Account in Xcode Settings, select your Personal Team in Signing & Capabilities
for the TrainingLog target, enable automatic signing, and select your connected
iPhone. Enable Developer Mode when prompted. If the bundle ID is unavailable,
choose a unique one. Free signing is for local development and expires periodically;
no paid membership or iCloud capability is required for this phase.

## Test

```sh
swift test --package-path TrainingCore
xcodebuild -project TrainingLog.xcodeproj -scheme TrainingLog -showdestinations
xcodebuild test -project TrainingLog.xcodeproj -scheme TrainingLog \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO
```

Choose a simulator listed by your Xcode if that particular model is unavailable.
GitHub Actions runs core tests and native UI tests on macOS, dealt out to three Macs. Files that already passed are not tested again, and a run
that found no free Mac starts again by itself (`.github/scripts`). Start the workflow by hand to test regardless. UI tests use isolated,
persistent SwiftData stores. Real training records are never used in tests.

## Design boundaries

- **TrainingCore:** value-type domain models, exercise identity, validation,
  workout lifecycle, bilingual search, revision/write conflict rules.
- **Persistence:** a repository boundary, with a local SwiftData implementation.
  Save commits before publishing new state. CloudKit is explicitly disabled.
- **Presentation:** SwiftUI system navigation, Liquid Glass controls, native forms
  and sheets. The language preference is persisted independently of training data.
- **Catalog:** 100 exercises generated from the web app's stable exercise IDs.
  Regenerate with `python3 ios/generate_catalog.py` from repository root.

The native app now includes:

- Starting/resuming workouts, logged-set editing, reordering/removal, notes, history and deletion.
- Standard web JSON import with preview, duplicate/conflict checks and atomic rollback; native and web-compatible exports.
- Suggested workouts using the web app's shared rules, check-in, muscle coverage, training preferences and the full profile questionnaire.
- Compact set logging with previous values, per-set suggestions, workout progress, exercise replacement, manually created supersets and drop sets, persistent rest/hold countdowns, haptics and opt-in notifications.
- Today dashboard with the weekly workout goal, streak, front/back muscle coverage map, 14-day average weight and program timeline.
- Workout completion summary with personal records, volume change against the previous session of the same routine, muscles trained and single-workout export.
- History editing with save or cancel as a whole: start time, sets, drop sets, and adding, removing and reordering exercises.
- Body weight and sleep on workouts, per-exercise weight steps and suggestion frequency, a prompt for workouts left open, and a planned InBody date.
- Plates per side for barbell sets, filtering exercises by muscle, unusual weigh-in flags, measurement trends and manual deload weeks.
- Exercise pictures in lists, animated technique, a record celebration and history grouped by month with search. Animations respect Reduce Motion.
- Swipe left on workouts, sets and measurements for options, including a red Delete.
- Library with searchable exercises and profile-based routine previews, start/resume, saved routine identity, bundled illustrations, technique details and media links.
- Strength and weight-trend charts, body measurements and InBody entries. Nutrition controls were retired to match the updated site; archived nutrition fields remain intact in imports/exports.

See [ARCHITECTURE.md](ARCHITECTURE.md) for the service/repository boundaries, data contract, research references and verification history.

Your signing team can be stored in a local, Git-ignored `Signing.local.xcconfig`:

```xcconfig
DEVELOPMENT_TEAM = YOUR_TEAM_ID
CODE_SIGN_STYLE = Automatic
```

This survives project regeneration. The default bundle identifier remains unchanged so installing an update can retain the existing app's local data.

## Device acceptance checks

1. Build and run with ⌘R. Confirm the workout saved with the earlier version is still present.
2. Set training preferences, preview a suggested workout, log a set, edit it and test the rest timer.
3. Relaunch and finish the workout; review its values and notes in History.
4. Export a native backup. Import a **copy** of a standard web backup, review the preview and compare the historical values.
5. Import it again: identical workouts should be skipped. A changed record with the same ID should block the import rather than overwrite it.
6. Undo immediately after import, then re-import. Add a measurement and verify undo refuses to erase this later change.
7. Check Progress, both languages and exercise media on the physical iPhone.
8. Open Library → Routines, set training preferences, expand a routine and start it. Return to Library during the workout and confirm Resume opens the same session.

Native and web data do not sync automatically. Recovery exports (`w26-recovery`) need reconciliation and are not accepted as standard imports. iCloud, cloud account integration and a complete visual/accessibility parity audit remain separate work. Generated personal routines use straight sets. The logger supports manually grouping adjacent exercises, drop sets, round ordering and default transition/rest durations.

## Migration gates

1. Compare a real backup against the imported native records on the physical iPhone. Automated checks use synthetic data only.
2. Check VoiceOver and large text on a device.
3. Run the full simulator UI suite and the device acceptance checklist after updates.
4. After Apple Developer enrollment, design CloudKit private database synchronization
   as a repository adapter. Use stable identifiers, explicit conflict resolution,
   offline retry and non-destructive migration tests. Keep portable snapshots so a
   future Android/Google Drive adapter is possible.
5. Validate on the physical iPhone and compare an imported backup with the source
   before considering the native app a replacement for the web app.
