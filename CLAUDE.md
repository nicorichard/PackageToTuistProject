Always add tests for new functionality, preferrably before the change is even made.

Before any task can be deemed complete run the tests using `swift test`. The task is not complete until ALL tests pass. AGAIN, don't stop iterating until tests have been run and are passing!

Record any notable patterns or significant insights that could aid in future iterations below:

## Regeneration is driven by file modification dates

`ConvertCommand.needsRegeneration` regenerates a `Project.swift` when it is older than the
`.package-description.json` next to it. So any new CLI option that changes generated output must
be folded into `ConvertCommand.generationStamp`, which is stored in that cache file as
`generation_options`. A changed stamp rewrites the cache file — reusing the cached description,
so SwiftPM does not run again — and the fresh modification date is what marks the package for
regeneration. An option left out of the stamp silently produces stale output until `--force`.

## Generated settings dictionaries must not repeat a key

Target and project settings are emitted as Swift dictionary literals, and a duplicate key in a
dictionary literal is a runtime trap, not a compile error — the failure would surface as a crash
inside `tuist generate`. `ProjectWriter.applyBuildSettings` therefore replaces a matching key in
place instead of appending.
