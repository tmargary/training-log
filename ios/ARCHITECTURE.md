# Native architecture and parity milestones

## Boundaries

- **Domain:** `TrainingCore` owns workout identity, revision and validation rules. Value types prevent an edited form from mutating stored data before save.
- **Application services:** `BackupService`, `MetricService`, `NutritionService`, `ExerciseLibraryService` and `WorkoutPlanning` handle separate use cases. They do not depend on SwiftUI or SwiftData.
- **Persistence:** `TrainingDataRepository` is injected into `WorkoutStore`. `LocalWorkoutRepository` is the only SwiftData adapter. It checks the expected snapshot, commits workouts and supporting collections together, and rolls back the context on failure.
- **Presentation:** SwiftUI views collect input and display state. The store publishes only after a successful repository operation. Historical exercise definitions remain snapshots when catalog names or units change.
- **Shared rules:** `SharedWorkoutPlanner` implements `WorkoutPlanning` using JavaScriptCore and a bundled build artifact generated from this repository's web domain rules. There is no WebView, browser storage, network execution, or evaluation of imported code. Each calculation gets a fresh context. A future Swift implementation must pass the same behavioral tests before replacing the adapter.

Prefer composition and protocol boundaries to inheritance. Keep platform objects out of domain models. Do not make one generic repository responsible for external synchronization; a future sync adapter must explicitly reconcile stable IDs and revisions.

## Backup contract

Standard `w26` version 1 backups and `training-log-native` version 1 backups are supported. Recovery exports (`w26-recovery`) are deliberately rejected until their multiple conflicting sources can be reconciled explicitly.

Preview is read-only. Identical records are skipped; conflicting identifiers or settings reject the entire import. Two active workouts are rejected. No import silently replaces existing data. Unknown fields, original IDs, source timestamps and original file bytes are retained. Native exports include all retained source files; web exports preserve unedited records and project explicitly edited fields back onto the original records. Source IDs are not coerced into UUIDs: native UUIDs and web identities remain separate.

Undo restores the last pre-import snapshot only if the current data still matches the committed post-import snapshot. Later workout edits or measurements make undo unavailable, preventing rollback from erasing new work. The checkpoint survives app restarts. File size is limited to 50 MB.

## Milestone 1: data and feature foundations

- Import preview, conflict detection, atomic persistence, rollback and both export formats.
- Edit logged sets, remove sets/exercises, reorder an active workout, delete completed workouts.
- Custom exercises, catalog overrides, HTTPS media links, bundled exercise images and exercise history.
- Weight, circumference and InBody entries with editing/deletion; strength estimates and charts.
- Nutrition targets, target-change history retention and rounded meal portions.
- Shared recommendation adapter and resource generation, with native interface integration next.

Validation: 19 native core tests, 95 web tests and an unsigned iPhoneOS build passed locally. Simulator and physical-device UI validation must follow; these checks do not establish full feature parity or verify the user's real backup.

## Milestone 2: recommendations and workout flow

- Native check-in for time, energy and sore muscles; recommendation preview with loads, repetitions, RIR and rest.
- Training preferences for equipment, program start, schedule, priorities and excluded exercises.
- Live muscle coverage, reasons for deferred muscle groups and explicit reporting of unmapped exercises.
- Persisted prescriptions and planned sets; creating a plan never marks a set as logged.
- Rest countdown survives app restarts, with haptics and opt-in local notifications. Discarding or finishing a workout cancels its rest timer.
- CI regenerates shared rules and native media and checks for drift. Local signing configuration is excluded from Git.

Validation: 20 core tests and an unsigned iPhoneOS build passed locally. A UI scenario for starting and resuming a recommendation is included for simulator CI; it has not been executed locally.

## Milestone 3: analytics and persistence hardening

- Strength series and 14-day weight averages now use the original web calculations through `TrainingAnalyzing`. Weight-trend exclusions share the same event rules.
- At this milestone, nutrition supported grams/hand portions, target history and weight events. These screens were subsequently retired in milestone 4. The full profile form is generated from the web questionnaire with bilingual labels.
- Workout and exercise notes are editable and preserved across exports. Custom distance units and unknown metadata survive edits and round-trips.
- Explicit persistence tests cover atomic import/undo, rollback on a failed save, stale snapshots, later edits and migration from the original workout-only schema.
- Deterministic ordering handles workouts with identical start timestamps.

The persistence tests were executed against the same repository source in a temporary macOS SwiftPM harness. They also belong to the iOS test scheme. This verifies the storage adapter, not physical-device UI behavior.

## Milestone 4: align with the simplified site

The web sources are synchronized with `main` at `ad208e2bc9ec3215da1de777793584aaa395fec2`. Git fetch was unavailable in the local network sandbox, so the 21 changed source/test files were read at that pinned revision through GitHub and verified against their Git blob hashes; the server bundle was rebuilt locally. This is a source synchronization commit, not a Git merge.

- Removed native nutrition screens, target editing, meal calculations and the retired questionnaire section. Existing nutrition targets, changes, display preferences, events and program-review data remain opaque stored fields and survive both backup formats.
- Library contains Exercises and Routines. `WorkoutRoutineProviding` separates shared-rule generation from `RoutineLibraryModel` and the SwiftUI screens.
- Routine generation reuses profile layouts, exercise substitutions, week progression, deload prescriptions and history-based load suggestions. Native execution explicitly uses straight sets. Superset transitions and drop-set execution remain unfinished.
- Stretching is a `WorkoutFocus` beside the whole, upper and lower body, chosen with `SessionFocusPicker` on Today, a planned day and a routine. `Stretching` (core) plans it from the 22 bodyweight holds in `scripts/stretches.json`, which `build-native-resources.mjs` checks and copies with the names of all other stretches to `Stretches.json`: 2 to 4 holds of 30 seconds, for each side where there are two. `SharedWorkoutPlanner`, `AIWorkout` and `SessionExchange` branch on `WorkoutCheckIn.stretching`, so all three creators can make one. Stretches have no muscle roles, and a session of nothing else (`WorkoutSession.isStretching`) is left out of weekly workouts, the review and `trained(on:)`; Health gets it as flexibility.
- The user's own routines (`OwnRoutine`) are records of the `routines` collection, so backups carry them. Like planned days they store no weights: `WorkoutRoutine.own` prescribes them when shown and started, applies the exchanges and drops unknown exercises. Merging an exercise renames it in routines and planned days. `RoutineEditor` makes one with `WorkoutBuilder` (algorithm, Apple's model or another AI through `SessionExchange.Ask.routine`); its `RoutineDraft` is stored only by Save. A routine is for weeks, so the last week does not affect the choice of its exercises (`isRoutine`). `WorkoutChoices` and `PlannedExercisesSection` are shared with `PlannedDayView`.
- Starting refreshes the routine from current data. An active workout is resumed rather than replaced. Optional routine identity persists in native records and maps to the web `day` field; records from earlier native versions still decode.
- Regression tests cover archived nutrition round-trips, routine availability, progression/deloads, identity export and backward decoding.

Validation: 26 core tests, 100 web regression tests, four repository persistence tests and an unsigned iPhoneOS build-for-testing. Simulator/device UI execution remains outstanding. The browser suite could not start because Playwright is unavailable locally and was not present in the offline npm cache.

## Milestone 5: dashboard and workout completion

- `TrainingDashboardProviding` supplies the Today dashboard and the completion summary from the shared web rules. `TodayView` recalculates when stored data changes, when the app becomes active and when muscle coverage is next due to change.
- Program progress and the timeline appear only after training preferences are set; otherwise Today shows the seven-day totals.
- `MuscleMap.json` is generated from the web muscle artwork as drawing commands and rendered with SwiftUI `Canvas`. The figures are hidden from VoiceOver; the same information is available as text.
- Finishing a workout shows the summary before returning to the app.

UI tests can start from synthetic history: `UI_TEST_SEED` is honoured only in debug builds, together with an isolated `-ui-test-store-id`, and only when that store is empty.

Validation: 32 core tests, 100 web regression tests, four persistence tests and five UI scenarios (including seeded dashboard and completion walkthroughs in both languages) passed locally, the last two groups on an iPhone 17 simulator (iOS 27.3). Physical-device checks remain outstanding.

## Milestone 6: editing finished workouts

- `WorkoutAmendment` holds the original workout and an editable draft: start time, exercises and their order, sets, drop sets and removal. Cancelling never touches storage, and `WorkoutStore.apply` rejects the edit if the stored record has changed since it was opened.
- Rescheduling moves every timestamp by the same amount and drops the superseded source timestamps, so web exports carry the new date while unknown fields are kept.
- The live workout and the history editor share the set form, exercise picker, reorder menu and error alert in `SharedComponents.swift`.

## Milestone 7: accessibility and web parity

- `AccessibilityAuditTests` runs Apple's audit for spoken names, touch targets, traits and undetected text on the five tabs and the workout, completion, details and editing screens. `ThemeTests` measures the WCAG contrast of the colours in `Theme.swift`. Rows that would clip use `AdaptiveRow`, and charts are read as a summary.
- Workouts carry body weight and sleep in the web app's `bw` and `sleep` fields. Finishing records the body weight as that day's weigh-in.
- `ExercisePreferences` stores the weight step and "suggest less often" in the web settings fields, so the shared planner uses them.
- A workout without activity for six hours offers to finish at its last logged set. The next InBody date can be planned and appears on the timeline.
- Number and date formats follow the device region in both languages.

VoiceOver navigation and the largest text sizes still need a manual check on a device.

## Milestone 8: remaining web features

- `PlateLoading` splits a barbell load into plates per side for the next set. Default bar weights are generated from the web rules and can be changed per exercise.
- `ExerciseFilter` filters the library and the exercise picker by name and by any number of muscles tapped on the body (`MusclePicker`). An exercise needs one of them; those that train most of the chosen ones come first.
- Body weight charts show 3 months, 6 months, a year or everything (`ChartPeriod`), one remembered choice for both. Averages, trends and the list of entries use all weigh-ins.
- Weigh-ins that differ strongly from their neighbours are flagged by the shared `weightFlags` rule. Body measurements and InBody values have trend charts, drawn by the same `TrendChart` as strength progress.
- The current week can be marked as a deload in the web app's `manualDeloads` setting, which also changes routine prescriptions and the timeline.

Not ported: the waist-to-height ratio. Cloud synchronization is a separate milestone.

## Milestone 9: visual design and motion

- `Motion` holds the shared timings. `motion(_:value:)` and `rollingNumber(_:)` apply them and do nothing when Reduce Motion is on. Logging a set stays immediate.
- `card()` is the one card surface. `ProgressRing` shows the weekly goal, and the rest timer has a countdown ring.
- Finishing a workout with a record counts up from the previous best and plays one short `CelebrationBurst`.
- `ExerciseThumbnail` adds bundled artwork to exercise lists through an in-memory cache. `ExerciseTechniqueImage` alternates between start and end positions, can be paused and starts paused with Reduce Motion.
- `WorkoutHistory` groups history by month. Search covers trained exercises and notes, not skipped exercises.
- The rest timer is one row and the next set scrolls into view, so the timer never covers it.

## Milestone 10: swipe actions

- `rowActions` is the one definition of swipe options for list rows. Finished workouts offer Delete, Edit and Notes; logged sets offer Delete, Edit and Repeat; measurements offer Delete and Edit.
- A full swipe never deletes. Workouts and measurements ask first. Deleting the only set of a finished workout offers to delete the workout instead.
- `duplicateSet` logs a copy after the original. In finished workouts the copy keeps the original's time, so analytics stay on the right day.

## Milestone 11: speed, consistent text and purposeful motion

- `LocalWorkoutRepository` keeps the stored data in memory and is its only writer. A save writes only changed workouts, and the value in memory changes only after storage succeeds. The library record no longer repeats workouts; import checkpoints stay complete.
- Routines, suggestions, analytics and the dashboard run through `inBackground`. The previous plan stays visible, dimmed, while a new one is calculated.
- The app target uses Swift 6 mode. Stores and models are `@Observable`, and the catalog is rebuilt only when exercises change.
- `Formatting.swift` is the only place that turns numbers, units and stored days into text. `BilingualError` gives app errors text in both languages; system errors keep the system language.
- A zoom transition connects an exercise picture to its details. Reaching the weekly goal plays one pulse and haptic per week, after the workout sheet has closed.
- Logging sets, charts, lists and tabs deliberately get no extra motion.

## Milestone 12: controls that make room

- The tab bar minimizes while scrolling down. Main screens use `compactLargeTitle()`, and search scrolls away with the title until pulled down.
- Library is one list (`LibraryView`): the title, the search, the buttons and the Exercises/Routines switch belong to both, and only the sections below the switch change, so nothing moves. The switch is the first section, so it does not stay pinned. A routine is one row with the pictures of its exercises and a round start button; its page (`RoutineView`) has the body, the exercises and the main start button.
- `RestTimerBar` is only the time in the corner, so the sets stay free. A tap opens the quick rests, or +30 s and Stop, beside it, and it closes by itself after a few seconds. The time is large, because the phone lies on the floor or a bench during a set, and it changes colour for the last ten seconds and at the end. A hold also shows its side and a Done button, because it often ends early.
- Only the sets are exchanged when another exercise opens. The strip is attached outside the view that gets a new `id`, because everything after `id` is built anew. The sets change in one step: a fade left the page empty while the new list was being built. `ActiveWorkoutScreenTests` films the page in a real window while it changes, which UI tests cannot do: they wait until everything is still. Use its `film` for other changes that must not flicker.
- The workout title shows elapsed time and sets while the totals card is scrolled away.

## Milestone 13: workouts outside the app, recovery import

- `WorkoutSessionModel.shared` owns the store, the rest timer and unsaved set values for the whole process. The app, the Live Activity, alerts and Siri all log through it, so rules are not repeated.
- The Live Activity (`Widgets/`, data in `Shared/`) receives finished text and holds no training rules. It is local to the phone and needs no push service. Its Log button carries the set's identifier, so a repeated tap cannot log a second set.
- `LiveActivitySync` refreshes it when the workout, timer, language or settings change. The rest end is its stale date, which makes the system redraw it when the rest is over.
- An activity that the system ended or refused starts again with the next change, or when the app is opened. One the user swiped away stays away for that workout. `LiveActivityController.status` tells Settings which of these happened, because a missing activity gives no other sign: off in iPhone Settings, removed, refused, or accepted by a system that may need a restart to draw it.
- Rest alerts name the next set and can log it or add 30 seconds. `RestNotifications` calls UIKit's completion handler on the main thread; the `async` form of that delegate method crashes.
- Siri, Shortcuts and the Action button can start or resume a workout, log the next set and start a rest. The screen stays on while a workout is open.
- `RecoveryBundle` turns the web app's recovery file into a standard backup. Per workout: finished beats unfinished, then more logged sets, then later activity. A workout deleted in the cloud stays deleted unless a copy has later activity. Older unfinished workouts are closed at their last activity.
- Unlike a standard import, recovery fills gaps: records that differ on this phone are kept and counted in the preview.
- Imported sets that were done but have unreadable values are kept with their original text and marked `needsReview`. They count as sets, but not towards volume or suggestions, until the values are filled in.
- `WaistToHeight` uses the latest waist measurement and the height in settings.

## Milestone 14: daily backups and restarts

- `DailyBackups` writes one standard backup file per day to `Documents/Backups`, visible in Files, and keeps the last 14. `DailyBackupSaver` saves a few seconds after a change and at once when the app goes to the background. An empty store is never saved over a backup.
- Restoring uses `BackupService.replacement`, an import plan that replaces everything, so Undo last import also reverts a restore. An imported file that conflicts with the phone's records can be applied the same way.
- iOS deletes these files together with the app, so `BackupFolder` can also copy each one to a folder the user picks, such as one in iCloud Drive. A bookmark keeps access across restarts and updates. After a reinstall the user picks the folder again; a file already there for that day is set aside under a number first, so a new installation never replaces it. Folders inside the app's own are refused.
- Values typed for sets that are not logged yet are stored in `UserDefaults`, like the rest timer, so closing the app, restarting the phone and updating keep them. Opening the store is tried again when the app becomes active, because storage can be locked right after a restart.

## Milestone 15: the workout screen

- `ActiveWorkoutView` shows one exercise at a time. `ExerciseStrip` switches between them and shows their progress, and `WorkoutExercisePage` holds the sets, previous sessions and notes. The screen follows the next set, also when it was logged from the Lock Screen.
- Only the current set is open for entry; the others take one line. `StepperField` changes a value by one weight step or one repetition, and typing replaces the suggested value.
- `ExerciseHistory` in the core finds finished sessions of an exercise under its current and older names. Suggestions, the workout screen and the library share it.
- `CurrentWorkoutBar` sits above the tab bar while a workout runs, so it can be reopened from every tab.

## Milestone 16: starting a workout and history

- `StartWorkoutCard` offers the suggested workout, the last one again or an empty one. It shares `PlanningViewModel` with the plan screen, so changes to time, energy, soreness or exercises show in both.
- `WorkoutPlan.removing` leaves exercises out and shortens the plan. `WorkoutStore.startRepeating` copies exercises, set counts and supersets of a finished workout; weights come from the usual suggestions.
- `TrainingFocus` turns the muscle data of a plan or workout into its title and body map. It uses the web app's rule: the strongest role of any exercise with a completed working set.
- History follows the web app: a Monday-first calendar with a dot per workout and months to swipe through, the chosen day in detail, then all workouts by month. A finished workout shows totals, records at that time, trained muscles and every set.

## Milestone 17: interactive body map and page review

- `MuscleExplorer` is the one interactive body map, used on Today, in History, in a finished workout and after finishing one. `MuscleFigures` finds the touched muscle, or the nearest one because some are narrow. The names below the figure offer the same choices to VoiceOver.
- `WorkoutStore.work(on:in:)` lists the exercises behind a muscle. Rows of a list cannot present screens, so the map sets a `TrainingDestination` that its screen opens with `opensTraining`.
- `TrainingPreferences` in `TrainingCore` offers choices but stores the free text the web app reads. Tests run every choice through the shared planner. Words the user typed elsewhere are kept.
- The former profile page is gone because most of its answers changed nothing. Goal, workout length, program length and favorite exercises moved to Training preferences, where each has a test that shows its effect on a plan. Unused answers stay in storage and backups until the user deletes them there.
- `build-native-resources.mjs` adds the strength goal and favorites to the shared rules for the iPhone app only, so the web app is unchanged.
- Progress lists the newest value of each measurement and one row with a sparkline per exercise, instead of a full chart for each.
- `workoutBar` is the one bar above the tab bar and shows the running workout. The Start button of a plan (`startsPlan`) belongs to its page and slides in and out with it, because the system shows and hides the bar at once.
- Every exercise shown opens `ExerciseDetailView`. Rows use `ExerciseButton`, headings above sets use `ExerciseHeader`, and the exercise picker has an info button because a tap there chooses the exercise.
- UI tests open every page in English, in Armenian with dark mode, and with large text.

## Milestone 18: web features on iPhone

- Added: the whole RepDB library in search, filters and the exercise picker; exchanging a suggested exercise and "dumbbells today"; rest per exercise; replacing after logged sets, optionally for later routines; reordering and renaming; logging a superset round at once; holds that log themselves, for one or both sides; live records and the reason for a suggested weight; timer sound and a test alert; sharing a workout and exporting the exercise list; an index of trained exercises and a weight or repetitions chart; the female body outline.
- Web-only: cloud sync, its diagnostics and the translation table.
- `WorkoutSession.combine` stores several edits as one revision, because the repository accepts one revision per save.
- `ExerciseLibrary.json` is generated. The catalog lists a library exercise only once it was trained or edited; searching and filtering reach the rest.

## Milestone 19: set styles

- A set can be wide, narrow or one-sided (`SetStyle`), stored in the set's record as `style`. Backups keep it. The web app ignores the field and compares all sets of an exercise together.
- `WorkoutLogging.style` offers the pattern of the last session, so alternating sets come back in the same order. Weights, "last time", records, trends and charts compare one style. Muscle work and volume count every set.
- A muscle below the weekly goal is left out of a suggested workout only when it is sore, still recovering, left out by the user or without equipment. If time has run out, it takes the place of an exercise for muscles that reached the goal (`missed` in `adaptive-planner.js`). Heavy hinges are never suggested; back extensions are. Sets without RIR count as moderately tiring, and nothing is left out because of them.
- The planner suggests a weight for the most frequent style of the latest session (`currentStyles` in `build-native-resources.mjs`) and names it in `PlannedExercise.style`.

## Milestone 20: matching and merging exercises

- `ExerciseMatcher` compares the words of a name with every known exercise and its aliases. Words that contradict each other (incline and decline, barbell and dumbbell) rule a match out, and seconds never match repetitions. A style word that only the imported name has ("single-leg", "wide") becomes the `SetStyle` of the sets.
- An import lists names that are new on the device. Clear matches are chosen in advance, and nothing changes until the import is confirmed. Library › More › Duplicate exercises does the same for existing data, and an own exercise can be merged from its page.
- `TrainingData.merge` moves workouts, preferences, replacements and notes together, and rewrites the retained web records so exports agree. It stores the choice in `settings.exerciseLinks`. `BackupService.preview` repeats those links on every file, so importing the same file again finds its workouts instead of adding them twice.
- A merge uses the import checkpoint, so "Undo last import or merge" reverts whichever came last until the data changes again.

## Milestone 21: choosing exercises

- An exercise is always chosen by search or by tapping a muscle (`CatalogView`). When it replaces another one, the list opens on that exercise's main muscle. Free text only creates an exercise whose name is unknown: `ExerciseEditor` lists similar known ones and refuses a taken name. The app's own exercises cannot be renamed.
- `WorkoutSession.changeExercise` corrects which exercise was done and moves its sets, in the running workout and in history. For an own exercise in several workouts, history also offers the change everywhere, which is a merge.
- An own exercise can have muscles (`MuscleRolePicker`), stored in its record as `muscles` with 1 for primary and 0.5 for assisting. `WorkoutStore.profiles` and the generated rules read them, so body maps, weekly goals and the muscle filter count the exercise. The web app ignores the field.
- Library exercises that RepDB doesn't have are in `scripts/library-additions.json`; their animation uses RepDB's pictures of the same movement and equipment, cropped by `ExerciseImages` where the address ends in `#xywh=`. The resource builder fails when an animation is missing.
- Armenian names of the library are in `scripts/library-names-hy.json`; the resource builder fails when one is missing. `LocalWorkoutRepository` adds them to workouts stored before they existed.
- `UnclassifiedExercisesView` lists own exercises without muscles (Today, and Library › More). The editor offers the muscles of the most similar known exercise.
- In a running workout, a held picture in `ExerciseStrip` follows the finger, the others make room, and the order is saved once on release. The button beside it opens the full list with handles.
- The workout's ••• button is an `OptionsPopover`, not a `Menu`. The system's menu prepares itself on its first opening after each start, which took 0.4 to 4 seconds on this screen; the popover took about 0.25.

## Milestone 22: a steadier workout screen

- Only the button at the top puts the running workout away. It is presented without a zoom transition, because that brings its own gesture for closing.
- The name above the sets opens the exercise in a sheet, which closes by swiping down and leaves the workout as it was.
- `WorkoutSession.undoSet` turns a logged set back into a waiting one with its values. The green check mark calls it, while the rest of the row still opens the editor. The rest that the set started ends.
- The log button is never disabled. An empty field stands for the value shown in grey, and a missing weight for zero, also on the Lock Screen. Without repetitions a tap leads to that field instead of storing anything.
- The open set shows its number, "Set 2 of 3" and a tinted row, and its button names the set. A second tap within 0.7 seconds of logging is ignored (`isRepeatedTap`), because the next set takes the same place on screen.
- `kettlebell_upright_row` is one of the app's own exercises, with muscles and technique. No picture source has it, so it shows RepDB's dumbbell upright row, listed under `standIns` in `exercise-media-sources.json`. The dumbbell exercise itself stays in the library. An own exercise of that name is offered under Library › More › Duplicate exercises. `repdb-kettlebell-upright-row` from `scripts/library-additions.json` is its twin: lists leave it out, and workouts logged with it keep working.
- Editing a number ends with a tap anywhere outside the fields, or by scrolling, because the number pads have no key for it. `closesKeyboardOnTapOutside` listens on the window only while its field is focused, and the tap still reaches the button below it.
- While the keyboard is open the rest bar steps aside, and only a running countdown stays as the small button. It returns as it was, because the list moving under the keyboard is not scrolling.
- A weight changed in the running workout counts for the waiting sets of that style after it, up or down, as soon as it is typed. It comes before the plan and before what those sets held. The planned repetitions stay.
- The plan raises a weight after two finished workouts in a row with every set at the top of the range, and never from the running one. Recorded RIR has to meet the target, and a missing one does not hold the weight back. Only a step above 10% needs RIR or two extra repetitions, which the page says (`lacksRIR`). The rule is `suggestCoachedLoad` in `training-domain.js`.
- `SuggestionPicker` sets how often plans choose an exercise: normally, less often or never. Never is the excluded list of the training preferences, which the planner and the routines leave out. The list can exist before the preferences are saved (`hasTrainingPreferences`), and does not start a program by itself. A listed exercise means only itself, even when its name contains another one.
- Every search for an exercise has two sections: `RecentExercisesSection` with the exercises of the last three months, latest first, and the entire library below it. The first six are shown until all are asked for. The search and the muscle filter apply to both.
- `SoundEffect` plays short sounds for a logged set, a finished exercise or workout and the last three seconds of a hold. They mix with music, follow the silent switch and the Sounds setting, which also covers the timer alert. The sounds are the app's own, drawn by `scripts/make-sounds.py`. The end of a rest, turning to the second side and the end of a hold each have a loud one, which their notification carries too; while the app is open it sounds the holds itself. Haptics also answer the timer buttons, RIR, undoing, removing and the last three seconds of a rest.
- Numbers that change on screen roll their digits: countdowns, the workout clock, set counts, weights and amounts. `StepperField` rolls a copy of its text while nobody types, because a text field cannot. The Live Activity uses `rollingDigits`, and the system decides how it animates a running countdown there.
- Tapping a picture in the strip opens its sets, which slide in from its side. Tapping the open one shows the exercise's own page, which grows from the picture. The strip keeps its scroll position out of view state, so sliding it redraws nothing.
- The ••• beside an exercise, live and in the history editor, is an options popover with a symbol on each row. The system menu it replaced was slow to open the first time.
- The pictures in the strip are slightly larger while a finger slides them, and return to their size when it lets go.
- Holding a picture in the strip only picks it up, and a trash can appears below the strip. Moved sideways, the picture changes places; dropped on the trash can, the exercise is removed at once, without a question; released anywhere else, it goes back. A small drift of the thumb does not count as moving. The picture's other actions are on the exercise's page, in the ••• menu and among its VoiceOver actions.
- After a set is logged, its check mark and the number and title of the next set land with a short bounce (`lands`). It takes about half a second, nothing waits for it, and Reduce Motion leaves it out.
- The set that holds a new record has a golden row and a trophy, and its estimated maximum stands above the sets. When it is logged the trophy lands, a light passes over the row once and the number climbs from the earlier best. `WorkoutLogging.record` tells which set it is. The screen of the next exercise names the record as well.
- `FinishMoment` covers the summary for about three seconds when a workout is finished. Every exercise draws its part of a ring, as long as its share of the sets; the parts close around a check mark and the total counts up. `FrameClock` counts only frames that were seen, here and in the opening. It fades in over the sets, and the summary takes their place underneath. A tap skips it. Reduce Motion and VoiceOver get a short fade to the summary.
- Adding to a running workout, the list starts with five suggestions (`NextExerciseSuggester`). It scores each exercise by what its muscles still lack over seven days, what today and the last two days tired, how heavy it is for this stage of the workout, and what the user usually did after the same exercises. Exercises already in the workout and the ones never to be suggested are left out, and the five cover different movements.
- Every exercise the planner knows has a rank from 0 to 5 (`LIFT_RANKS` in `adaptive-planner.js`) for how many muscles it works and how much weight has to be controlled. Big lifts are ordered by it. On a hard day it also decides what is chosen, the AI sees it and gets only the hardest lifts of each movement, and `AIWorkout.assemble` places the big lifts first.
- Beginner versions of a lift, such as wall push-ups, are offered only when there is no weighted exercise for the same muscles (`withoutBeginnerMoves`). This holds for the algorithm and for the list the AI chooses from.
- Priority muscles come first in the planned workout and behind the + button, whatever the past week holds. The plan then fills the weekly gaps and uses the rest of the chosen time; soreness still leaves a muscle out.
- Screens do not set up the body themselves: `BodyViews.swift` has the one to tap (`BodyPicker`), the group choice (`MuscleGroupPicker`) and the small one beside a title (`BodyThumbnail`). `MuscleFigures` only draws.
- Muscles are chosen on the body figure, never from a list of names: filters, sore muscles, priority muscles and an exercise's muscles. VoiceOver gets the names as actions on the figure.
- Apple Health sync, off until turned on in Settings (`HealthSync`, with its rules in `HealthExchange`): finished workouts go to Health; body weight, sleep and the heart rate of a workout come from it. A watch, such as an Amazfit through the Zepp app, reaches the app this way. Weight and sleep are read when the app comes to the front and followed while it stays there (`HealthSync.follow`); a day the user typed in or deleted is left alone. Health hides a denied permission behind an empty answer, so Settings shows when it was last read and on how many days it had something.
- A session is chosen by what to train (full, upper, lower or groups on the figure), time, effort and creator. Both creators follow `TRAINING_RESEARCH.md`: the algorithm in code, the AI through a short summary the user can rewrite in Settings (`CoachingRulesView`, stored as the `aiRules` setting). The AI creator (`AIWorkoutModel`, the language model built into iOS, on the phone) picks and orders numbered exercises from the planner's candidates, given the goal and each past set's weight, reps and reps in reserve; `AIWorkout.assemble` keeps its answer within the time and the session limit of a muscle. Tests stand in for the model with `UI_TEST_AI`. A hard day favours heavy multi-joint lifts, gives them one more set and ends sets 1–2 reps short of failure; the export keeps each exercise's planned `targetRir`, so the progression rules do not read such sets as too heavy.
- A session can be planned with an AI outside the app. `SessionExchange` writes a briefing (goal, preferences, body weight, the past 7 days, coaching rules, exercises and the reply format) to copy, and reads the JSON code block of the answer. The answer comes back by pasting; it is checked, shown, and only started by the user.
- Planning ahead is separate from starting a workout: `PlanAheadView`, behind the calendar button on Today, shows two weeks. `WeekPlanner` fills the next seven days with the usual planner, treating the workouts planned before each day as done; those expected workouts are never stored. A `PlannedDay` is kept in the `planned` collection, so backups carry it, and holds exercises, sets and ranges but no weights. `nativePrescribe` picks the weights on the day. Days older than a week are forgotten; a missed one can be done today.
- The goal "Gain weight" is for lean people. It trains exactly like Muscle. `WeightGain` compares the weight trend of four weeks with 0.25–0.5% of body weight a week and gives the protein range; Today shows both (`WeightGainCard`) with a guide and its sources. Both AI requests hear the goal, the pace and the split days planned for the next two days (`AIWorkout.gaining`, `plannedNext`).
- The plan screen reads top to bottom: today's choices, then who builds (`WorkoutBuilderCard`: algorithm, Apple AI or another AI), then the workout and one start button. The choices apply to all three, so a new way of building belongs in that card, not elsewhere on the screen.
- The user's own exercises can have up to six pictures, picked in the order of the movement and shown as its animation (`ExercisePicturesEditor`). Each is stored as a small JPEG inside the exercise record (`frames`), so backups and imports carry it. Muscles are chosen on the body.
- A new exercise is checked while its name is typed (`ExerciseRecognition`). Names are compared first; then Apple's on-device model says what the name means and picks from a shortlist of twelve which known exercise is the same and which moves most alike (`ExerciseRecognitionModel`). Without the model the comparison of names stands. Muscles, unit and pictures of the closest exercise of the app are filled in, and anything the user changed stays. The pictures are not copied: the record's `picturesOf` names the exercise they belong to, and its own pictures replace them.
- Coming days can be planned by the algorithm, Apple's model or another AI app, like today's workout: `WorkoutBuilder` is the shared control, `PlanAheadBuilder` fills the week or one day. Apple's model is asked day by day, and what is planned before a day counts as trained (`WeekPlanner.request`). Another AI gets one request for all open days and answers with a `days` list (`SessionExchange.Ask.days`, `parseDays`). Its weights are ignored, because planned days get theirs on the day, and days the user planned or changed are kept.
- Today reviews the seven days up to now against the seven before (`WeeklyReview`): workouts, sets, kilograms, and up to three insights such as a record, a muscle short of its weekly sets, sleep or body weight. All numbers are counted in Swift. Apple's on-device model only chooses the insights and writes one or two sentences (`WeeklyReviewModel`); sentences with a number that is in none of the facts are dropped. The answer is kept with its prompt, which contains the date, so it is asked for again once a day or when the facts change. In Armenian, which the model does not write, and on phones without the model, the insights stand alone.
- Progress opens a report for each month (`MonthlyReport`, `MonthlyReportView`): workouts, time, volume and sets beside the month before and over twelve months, personal records, training days, sets by body region and muscle, and the most used exercises. It opens the last month with a workout, so the first days of a new month show the one that ended. A month that still runs is compared with as many days of the one before. A record beats an earlier session in the same set style, as during a workout; the first time of an exercise is none. Stretching sessions are left out, as in the weekly review. The report is shared as a picture (`ReportPicture`) that holds only its numbers.
- Starting a workout and logging a set are made to be felt. Their buttons (`PunchButtonStyle`) give way deeply with a firm tap and bounce back; a logged set sends a ring out from the next button (`ripples`); and a new workout opens with a heavy tap and a rising sound, however it was started. Reduce Motion leaves out the movement.
- `NextExerciseMoment` fills the page for about two seconds when an exercise is done and names the next one. A tap skips it. It is left out between the exercises of a superset, and VoiceOver announces the name instead. With Reduce Motion it only fades.
- The app icon stands for body, soul and spirit: a solid pomegranate ring, a soft teal ring inside it and a point of light. `Assets.xcassets` holds it in light, dark and tinted versions. `OpeningAnimation` puts the same three together when the app starts, on the colour of the launch screen, which is light or dark as well. The ring and the soft circle swing around each other and land as the two o's of “Amoor”. They join again, and the camera flies through the ring into the app. It takes three seconds. `OpeningMoment` holds the timing and `OpeningScene` draws any moment of it on one canvas. The word stays in Latin letters in Armenian as well, like under the icon, because “Ամուր” has no o's. `Wordmark` shows the finished word as the title of the Today page, drawn by the same `OpeningScene`. A tap skips it, Reduce Motion only fades the finished word, and UI tests leave it out.

## Milestone 23: muscles in the library and over the week

- `MusclePicker`, the body to tap for a muscle, is shared by the exercise library and the page for adding an exercise. The library uses `MuscleFilter` instead: one row whose body opens on a tap and closes with a choice, so the exercises are on screen at once. It gives way to the results of a search.
- `TrainingFrequencyView` (Today › Training frequency) charts `TrainingDashboard.daily`: muscles in rows, days in columns. Choosing a muscle on Today's body map shows the same squares for that muscle (`MuscleWeek`).
- `TrainingDashboard.days` has an eighth day when part of the same weekday of last week is still within the 168 hours, so the days always add up to the credits.

## Milestone 24: the app's own animations

- `App/Clips` holds a clip per exercise, named after its identifier: one silent repetition, drawn from code in `exercise-animations`. `make.py --app` draws and adds them. Xcode picks up the folder itself, so a new clip needs no code. `ExerciseClips.json` in the same folder lists exercises that share another one's clip.
- `WorkoutStore.clip(for:)` finds the clip. The exercise page and the page between two exercises play it with `LoopingClip`. Exercises without one, and the small pictures in lists, keep their pictures.
- Before a clip plays, the audio session becomes ambient, because the default one would stop the user's music.
- The credits of the body model (MHR) and the muscle map (BodyParts3D) are on the page of every exercise with a clip and must stay with the clips.
- `Clips` also holds common mistakes, named `rdl--knees` after the exercise and the mistake and drawn by `make.py --app --mistakes`. `Resources/ExerciseMistakes.json` explains them in both languages; one without a clip is not shown. The exercise page has a picture of each under the muscles, and a tap plays it next to the right movement. Both clips have the same length and start together, so they stay in step (`LoopingClip`, `ClipLoop`).

## What only the system can show

- iOS answers a mistake with silence: a Live Activity, an alert or a sound is simply missing. So whatever the app hands to the system is tested, and a failure is shown to the user instead of only being logged. `test/ios-project.test.js` refuses a `logger.error` that nobody sees.
- `LiveActivityController` decides, and `PhoneLiveActivities` only passes it on to ActivityKit. Tests give the controller a phone that refuses in the background, ends activities by itself, is not allowed to show them, or whose user swiped them away. iOS says `dismissed` whoever took an activity away, so the controller remembers whether it ended it itself.
- `SystemHandOffTests` run inside the built app. They check that the widget is in it and belongs to it, that alerts have their buttons and sounds, that the Lock Screen's buttons reach the running workout, and draw the Lock Screen in every state: the system cuts it off above 160 points.
- A menu that opens while typing leaves a keyboard that belongs to no field, unless the field keeps its focus meanwhile. `KeyboardRemains` clears it when a set is logged or a page closes.
- One UI test pulls down the real Lock Screen, also after the app was closed. What no simulator can show is a real iPhone that has lost the widget after an update. Restarting it helps, and Settings says so.

## Design references

Reviewed on 2026-12-22 as inspiration, not copied code:

- [Iron](https://github.com/karimknaebel/Iron): SwiftUI application with a separate WorkoutDataKit module; GPL-3.0.
- [LiftLog](https://github.com/LiamMorrow/LiftLog): device-local workout logging and portable export; AGPL-3.0.
- [wger](https://github.com/wger-project/wger): distinct workout, nutrition, measurement and exercise-library features; AGPL-3.0-or-later.

The bundled images are reused from this repository's existing web media. Pictures of the other library exercises load on demand from the same pinned RepDB revision on raw.githubusercontent.com and stay in a 100 MB cache. This is the app's only network request, and it carries no user data. `MediaAttribution.json` records the pinned RepDB and Open Exercise Illustrations sources and license links. No code or assets were imported from the three reference apps.

## Cardio

- Records hold seconds. `TimeUnit` decides how they are typed and shown: minutes for the exercises in `Cardio`, seconds for holds, or what the user chose under the field or on the exercise's page. The choice is in the `timeUnit` setting. Minutes are read as `12`, `12.5` or `6:11`.
- A set on a cardio machine can have a level, kept in its record as `level`. `Cardio` says what the number means: a level, an incline or a speed. Zero stands for none, and the next set starts from the last one.
- `SetMeasure` is the one place that turns the values of a set into text. It knows the unit, the choice of minutes and the kind of level.
- Unsaved values (`SetDraft`) hold seconds, so the Lock Screen logs the same time whichever unit was typed.

## Regeneration and validation

```sh
python3 ios/generate_catalog.py
node scripts/build-native-resources.mjs
swift test --package-path ios/TrainingCore
npm test
cd ios && xcodegen generate
```

`App`, `AppTests` and `AppUITests` are synced folders: Xcode picks up their files itself. Generate the project again only when `project.yml` changes, or a file is added to `Shared` or `Widgets`.

In an already sandboxed development environment, SwiftPM may require `--disable-sandbox` to avoid a nested sandbox error. This does not change the outer environment's permissions. Do not persist local signing identities or machine-specific build settings in version control.
