# Lugat — Project Brain (CLAUDE.md)

> Read this first, every session. Keep it short and current. Details live in `REBUILD_PLAN.md`.

## What this app is
Lugat is an **offline Turkish dictionary** (TDK / Güncel Türkçe Sözlük data). A user types a word,
gets prefix-autocomplete suggestions, taps one, and reads its full entry: meanings, examples with
their authors, grammatical properties, and related proverbs. Everything ships in-app — **no network,
no accounts, no backend.**

## The rebuild in one line
Rebuild the UI and data layer from scratch in modern Swift, **reusing the existing data files
unchanged**. The old Swift code is a spec, not a foundation.

## Target stack (decisions — do not re-litigate without reason)
- **Swift 6**, strict concurrency on.
- **SwiftUI** for all UI. No Storyboards, no UIKit view controllers.
- **@Observable** (Observation framework) for view state. No Combine, no `ObservableObject`.
- **async/await** for all DB access — queries run off the main thread.
- **GRDB** (via Swift Package Manager) for the SQLite layer. No raw `sqlite3` C API. No CocoaPods.
- **Deployment target iOS 18** (build with Xcode 26). Adopt iOS 26 Liquid Glass styling where it's free.
- Architecture: `Repository (GRDB) → @Observable ViewModel → SwiftUI View`. Keep it thin — this is a small app.

## Assets to carry over UNCHANGED (the valuable part)
- `gts.sqlite3` — 24 MB, **read-only**, bundled. Copy from the old `Lugat/assets/`. Do not regenerate.
- `autocomplete.json` (~92k words) and `autocompleteSapka.json` — bundled, used for prefix search.
- App icons / colors in `Assets.xcassets` — reuse or refresh, your call.

## Database schema (read-only; carries over intact)
Counts: madde 92,406 · anlam 122,601 · ornek 34,614 · atasozu 15,312 · yazar 244 · ozellik 65.

| Table (Turkish) | Model (English) | Key columns |
|---|---|---|
| `madde` | `Entry` (headword) | `madde_id`, `madde` (word), `madde_duz` (flattened), `lisan`, `telaffuz`, `birlesikler`, `cogul_mu`, `ozel_mi` |
| `anlam` | `Meaning` | `anlam_id`, `madde_id`, `anlam_sira` (order), `anlam` (text) |
| `ornek` | `Example` | `ornek_id`, `anlam_id`, `ornek_sira`, `ornek` (text), `yazar_id` |
| `yazar` | `Author` | `yazar_id`, `tam_adi` (full name), `kisa_adi` |
| `ozellik` | `Property` | `ozellik_id`, `tam_adi`, `kisa_adi` |
| `atasozu` | `Proverb` | `madde_id`, `madde` (text) |
| `anlam_ozellik` | join | `anlam_id` ↔ `ozellik_id` |
| `madde_atasozu` | join | `madde_id` ↔ `atasozu_madde_id` |

Object graph: **Entry → many Meanings → many Examples → one Author; Meaning → many Properties;
Entry → many Proverbs.**

## Known bugs in the OLD code — do NOT reproduce these
1. **N+1 query storm.** `Utils.GetItem` fires a separate query per row / meaning / example / author in
   nested loops. Replace with GRDB associations or a handful of batched `WHERE id IN (…)` queries.
2. **Statement leak.** Old code never calls `sqlite3_finalize`. GRDB handles this for you.
3. **String-interpolated SQL** (`madde LIKE '\(x)'`). Always use GRDB parameter binding.
4. **Main-thread DB access.** All lookups must be `async` off the main actor.

## Feature checklist (parity target)
- [ ] Search field with live prefix autocomplete (max ~10 results, de-duplicated).
- [ ] Entry detail: meanings in order, examples in italics under each meaning, author name after example, properties, proverbs.
- [ ] Proverb detail view (its own meaning + examples + author).
- [ ] Share (word / proverb text) via the system share sheet.
- [ ] Dismiss-keyboard-on-tap, focus search on launch.

## Conventions
- English identifiers in code; keep Turkish only for user-facing dictionary text and DB column names.
- One SwiftUI view per file. ViewModels are `@Observable` and `@MainActor`.
- No third-party deps except GRDB. No analytics, no network code.
- Preserve the app's Turkish UI strings (title "Lügat", etc.).

## Working agreement
- Build in **vertical slices** (see REBUILD_PLAN.md), not layer-by-layer.
- Keep the OLD project buildable as a behavior reference while rebuilding.
- Update this file when a decision changes. Update the plan's checkboxes as slices land.
