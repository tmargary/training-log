# Training Log — native iOS development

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
GitHub Actions runs core tests and native UI tests on macOS. UI tests use isolated,
persistent SwiftData stores. Real training records are never used in tests.

## Design boundaries

- **TrainingCore:** value-type domain models, exercise identity, validation,
  workout lifecycle, bilingual search, revision/write conflict rules.
- **Persistence:** a repository boundary, with a local SwiftData implementation.
  Save commits before publishing new state. CloudKit is explicitly disabled.
- **Presentation:** SwiftUI system navigation, Liquid Glass controls, native forms
  and sheets. The language preference is persisted independently of training data.
- **Catalog:** 98 exercises generated from the web app's stable exercise IDs.
  Regenerate with `python3 ios/generate_catalog.py` from repository root.

The first development slice supports starting/resuming a workout, adding exercises,
logging weight/quantity/optional RIR, completing workouts, viewing history, seven-day
summary, bilingual search and language preferences. It does not yet implement all web
features or import existing web data. Completed records are protected from accidental
replacement; intentional edits and deletion will need explicit domain operations.

## Migration gates

1. Create fixtures from the web storage schema (synthetic only); implement versioned
   import/export with dry-run report, duplicate detection and rollback tests. Preserve
   stable exercise identifiers, workout identity, timestamps, kg, RIR and history.
2. Port the existing planner and muscle coverage rules using shared golden fixtures
   from the web version; add measurements and remaining settings and compare results.
3. Implement native editing, deletion, recovery and accessibility coverage.
4. After Apple Developer enrollment, design CloudKit private database synchronization
   as a repository adapter. Use stable identifiers, explicit conflict resolution,
   offline retry and non-destructive migration tests. Keep portable snapshots so a
   future Android/Google Drive adapter is possible.
5. Validate on the physical iPhone and compare an imported backup with the source
   before considering the native app a replacement for the web app.
