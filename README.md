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

Exercise cards use bundled illustrations from [RepDB](https://repdb.co/). See the [media sources](exercise-media-sources.json) for provenance.

