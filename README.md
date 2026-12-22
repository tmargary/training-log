# Training Log

Training Log is a mobile workout planner and training diary with English and Armenian interfaces. It uses your recent training to suggest a session and makes it easy to swap exercises, record sets, and review progress.

## From recommendation to workout

```mermaid
flowchart LR
    A["Last 7 days of training"] --> D["Suggested workout"]
    B["Time, energy and soreness"] --> D
    C["Available equipment"] --> D
    D --> E["Swap exercises or start"]
```

- **Plan the session.** Set your available time and optionally report energy and soreness. The planner prioritizes eligible muscles with no recent work and explains why a gap was skipped.
- **Train and log.** Record reps, weight or timed holds. Rest timers provide audio cues and vibration on supported devices.
- **Review progress.** Tap a muscle on the interactive body map to see its logged exercises and completed work sets across the past seven days.

## How muscle coverage works

```mermaid
flowchart TD
    A["Completed work sets"] --> B["One exposure per muscle per workout"]
    B --> C["Primary work earns 1 credit"]
    B --> D["Assisting work earns ½ credit"]
    C --> E["Rolling 7-day coverage"]
    D --> E
```

Multiple sets of the same exercise contribute to the set totals. Each workout contributes at most one coverage credit per muscle.

## Run locally

Use a recent version of Node.js.

```sh
npm run dev
npm test
npm run build
```

- [Client and exercise library](src/client/)
- [Server and workout records](src/server/)
- [Automated tests](test/)
- [Published app](https://tigran-training-log.resplendentginger4.chatgpt.site)

Language preference is managed by `src/client/language.js`; `shell.js` renders the startup labels, and `locale.js` handles dictionary messages and legacy DOM translations. The build embeds the locale with the HTML to avoid mismatched versions; the compatibility endpoint also initializes the language controller for older pages. `npm test` rebuilds the worker before running regression tests.

## Release verification

Run `npm install` and `npx playwright install chromium` on a development machine, then run `npm run test:release` before publication. It runs the unit/integration tests against a newly built Worker and the mobile-sized browser smoke tests in both languages. The smoke tests run the actual Worker over a loopback-only HTTP server using a fresh in-memory storage bucket, so testing never modifies production workouts. They cover returning-user startup, all four tabs, exercise library, language switching, reload, and starting, logging, reloading and finishing a workout; the test asserts the completed session survives reload and the existing history is unchanged. An unavailable browser is a failed release check, not a passing test.

GitHub Actions runs the release check on every push and pull request in Chromium and WebKit (the browser engine used by iOS Safari). Do not publish normal application changes unless both jobs pass. For local runs, use `PLAYWRIGHT_BROWSER=webkit npm run test:release` after installing WebKit.

The standard test suite also executes the assembled locale, training domain and exercise catalogue scripts together without injecting application dictionaries.

Exercise cards use illustrations from [RepDB](https://repdb.co/). The full RepDB catalog is searchable by name or equipment in Add Exercise and the exercise library. New illustrations load on demand from the pinned release in [media sources](exercise-media-sources.json).

To refresh the in-app catalog, download the matching RepDB `exercises.json`, run `python scripts/import-repdb.py /path/to/exercises.json`, and run `npm run build`. Keep the existing ID mappings when updating the pinned release.



### Localization migration

The language controller is the single source of truth. New and migrated renderers
must render whole messages from the bilingual `messages` catalog, with named
parameters for counts, units and sentences. Use `trainingLocale.number()` for
numeric presentation; domain storage stays unchanged. Do not assemble sentences
from translated fragments or add Armenian literals to migrated renderers.

`src/client/workout-summary.js` is the first completion-screen rendering boundary:
it computes a language-independent model, then renders localized messages and
formatting. Its markup opts out of the older DOM phrase replacement mechanism.
The build checks bilingual key/parameter parity and rejects Armenian literals in
that module. Unit tests exercise PR/no-PR, duration, volume comparison, remaining
workouts, number formatting and both languages; the release browser flow checks
the entire completion sheet for language leakage.

The old DOM translator still supports unmigrated legacy views. Migrate those
screen-by-screen, using the same explicit message API and synthetic-fixture
release tests, before removing the translator. User-authored content and
imported custom names must not be rewritten. Do not treat the absence of Armenian
in a screenshot as proof that every state is localized.


The retired Nutrition tab redirects old bookmarks to Progress → Weight. Legacy
nutrition targets, change history and profile answers are retained in storage and
backup exports, but no longer have editing controls. Body weight, measurements,
and strength history continue to be available under Progress.

### Training plan references

The initial workout planning references were checked on 2026-12-04:
- [ACSM position stand on resistance training progression](https://pubmed.ncbi.nlm.nih.gov/19204579/)
- [KDIGO 2025 ADPKD guideline, chapter 7](https://kdigo.org/wp-content/uploads/2025/01/KDIGO-2025-ADPKD-Guideline.pdf)
