# Lugat — Project Brain (CLAUDE.md)

> Read this first, every session. Keep it short and current. Details live in `REBUILD_PLAN.md`.

## Status
**The rebuild is complete — all of `REBUILD_PLAN.md` (Phases 0–5) is shipped.** The app is the
single `LugatApp/` project (XcodeGen-generated from `LugatApp/project.yml` — run `xcodegen generate`
after adding/removing files; never hand-edit the `.xcodeproj`). The old UIKit `Lugat/` project has
been removed; it survives in git history (commit `395899b` and earlier) if you need the behavior
reference. What's left is only the optional/later list in the plan (history, favorites, haptics, etc.).

## What this app is
Lugat is an **offline Turkish dictionary** (TDK / Güncel Türkçe Sözlük data). A user types a word,
gets prefix-autocomplete suggestions, taps one, and reads its full entry: meanings, examples with
their authors, grammatical properties, and related proverbs. Everything ships in-app — **no network,
no accounts, no backend.**

## The rebuild in one line
Rebuilt the UI and data layer from scratch in modern Swift, **reusing the existing data files
unchanged**. The old Swift code was a spec, not a foundation (now gone; see git history).

## Target stack (decisions — do not re-litigate without reason)
- **Swift 6**, strict concurrency on.
- **SwiftUI** for all UI. No Storyboards, no UIKit view controllers.
- **@Observable** (Observation framework) for view state. No Combine, no `ObservableObject`.
- **async/await** for all DB access — queries run off the main thread.
- **GRDB** (via Swift Package Manager) for the SQLite layer. No raw `sqlite3` C API. No CocoaPods.
- **Deployment target iOS 18** (build with Xcode 26). Adopt iOS 26 Liquid Glass styling where it's free.
- Architecture: `Repository (GRDB) → @Observable ViewModel → SwiftUI View`. Keep it thin — this is a small app.

## Assets (UNCHANGED — the valuable part)
All bundled in `LugatApp/LugatApp/Resources/`:
- `gts.sqlite3` — 24 MB, **read-only**, opened with `immutable=1`. Do not regenerate.
- `autocomplete.json` (~92k words) — the prefix-search word list. (The old `autocompleteSapka.json`
  was deleted: `TurkishText.fold` folds circumflex vowels, which subsumes that plain→circumflex map.)
- `Fonts/` — Playfair Display and Source Serif 4 (variable TTFs from google/fonts, SIL OFL; licenses
  ship beside them). Registered via `UIAppFonts` in `project.yml`; use `Font.lugat(_:_:relativeTo:)`.

## Visual design (direction A, "Kâğıt ve Mürekkep")
Chosen 2026-12-19 from the design canvas https://claude.ai/artifact/5SsAmRrDyFTp229ahHUZc6.
A printed dictionary page: paper, ink, hairline/double/dotted rules, one cherry accent. Tokens live in
`Core/Theme` (`DesignTokens`, `Typography`) and color assets (Canvas, Page, Ink, Lead, Rule, Leader,
ExampleInk, AccentColor = cherry). Headwords/titles: Playfair Display; reading text: Source Serif 4.
Uppercase labels must use `TurkishText.upper` (never `textCase`, which would drop the dot on İ).
The app's development language is `tr`, so system controls read in Turkish ("Sil", not "Delete").
Colors live in `LugatApp/Theme.xcassets`, shared with the widget extension; `Assets.xcassets` holds only the app icon.
- **Share uses `ShareButton`, NOT `ShareLink`** (`Core/Components/`). `ShareLink` on iOS 26 morphs the
  sheet out of the source button and flashes a square-cornered shadow behind it on dismiss.
  `ShareButton` presents `UIActivityViewController` directly. The detail toolbar's star and share are
  two `ToolbarItem`s split by `ToolbarSpacer(.fixed)` (iOS 26): a shared glass capsule also flashes a
  shadow. Don't revert either.
- **The search field has no inner clear (x) button**: "Vazgeç" beside it clears the query.

## Word of the day
One word per local day, the same in the app, widgets, watch and complications.
`DictionaryRepository.scatteredOffset` maps the day index through a permutation (Feistel network,
cycle-walking) of the ~74k eligible words, so neighboring days land on unrelated words and no word
repeats for ~200 years. It is stateless on purpose: no per-process history, so every target agrees
and widget timelines can compute future days.

## Widgets (`LugatApp/LugatWidgets`, target `LugatWidgets`)
"Günün Kelimesi" in small, medium, Lock Screen rectangular and inline sizes; iOS 26 also shows the
small one in StandBy and on the CarPlay dashboard, where the paper background is removed and a
system-font layout is used. The extension compiles the theme and `Data/Dictionary` sources itself
(see `project.yml`) but does **not** copy `gts.sqlite3` or the fonts: `AppResources` finds them in
the containing app bundle. Tapping a widget opens `lugat://kelime/<word>` (`DeepLink`), handled in
`SearchView.onOpenURL`.

## Voice search (`Features/Search/Voice`, iPhone)
The mic in the search line runs `SFSpeechRecognizer` (tr-TR) with `requiresOnDeviceRecognition`:
audio never leaves the device. iOS 26's `SpeechTranscriber` has no Turkish, and `DictationTranscriber`
needs iOS 26. Without Turkish dictation on the device the app explains how to set it up; simulators
land there too. Partial transcripts fill the field. Recognition stops after 1.2 s of silence, a second
tap, or 8 s. An exact headword opens directly. `VoiceSearchModel` sits behind the `SpeechEngine`
protocol; tests and UI tests use `ScriptedSpeechEngine` (`-voiceScript <text>`, Debug builds only).
The watch has no Speech framework, and its "Sesle ara" row is still marked "sonraki sürüm".

## Root lookup ("kök bulma", `Data/Autocomplete/RootFinder.swift`)
An inflected word maps to its headword: "kitaplarımızdan" → kitap, "gidiyorum" → gitmek. The
algorithm takes the longest beginning that is a headword (as is, or with -mak/-mek) whose remainder
is a valid suffix path. `Suffixes` is a small state machine: nouns go plural → possessive → case →
copula; verbs go voice → negation → tense → person, or a participle turns the verb into a noun.
Sound changes are undone (kitab→kitap, burn→burun, hakk→hak, anlı-yor→anla). It's our own code
on purpose: iOS's `NLTagger` `.lemma` knows Turkish, but its model is an on-demand download (it
timed out on the simulator), and the app makes no network use. Search shows "SÖZLÜK BİÇİMİ ·
bk. kitap" (design by Fable): instead of "no results" when no headword starts with the query,
otherwise above the suggestions. Voice search opens the root of a spoken inflection.

## Reverse dictionary ("anlamdan kelime bulma", `Data/Definitions`)
A description finds the word: "kalpte oluşan duyguların kaynağı" → gönül. `definitions.sqlite3`
(1.2 MB, content-less FTS5) indexes every definition by its words' roots (`DefinitionTerms`, built on
`RootFinder`), so suffixes don't matter. **Rebuild it with `Tools/build-definitions-index.sh` after
changing `RootFinder`, `DefinitionTerms` or the data**: the app reduces queries with the same code.
Queries of 2+ content words search it; hits are ranked by shared roots, rarer ones weighing more
(IDF), one per headword. Strong hits share ≥2 and half the words; otherwise up to 5 show as
"Yakın anlamlar". Results sit below the prefix suggestions as "ANLAMINA GÖRE" (design by Fable).
The watch compiles `Data/` but does not ship the index.

## Share as image (`Features/Share`)
The entry and proverb pages share a 4:5 card (360×450 pt rendered at 3× = 1080×1350, always light
paper; design by Fable): running head, headword, meta line, as many meanings as fit, "+N ANLAM
DAHA", a "Lügat" foot. `ShareCardView` tries variants with `ViewThatFits` (an example outranks a
third meaning); the variants get all the free height, so don't put a `Spacer` beside them. The
toolbar icon and "KARTI PAYLAŞ" share the image, "METNİ PAYLAŞ" the text: apart on purpose, since a
mixed payload can hide image-only targets. "Görüntüyü Kaydet" needs `NSPhotoLibraryAddUsageDescription`.

## iPad (regular width)
The app targets iPhone and iPad (`TARGETED_DEVICE_FAMILY "1,2"`, app and widgets; every orientation on
iPad, portrait only on iPhone). `SearchView` switches on the horizontal size class: compact keeps the
iPhone `NavigationStack`; regular is a `NavigationSplitView` with the search page as the sidebar
(320–400 pt) and a detail `NavigationStack` (links inside an entry push there). The detail opens on
the word of the day ("GÜNÜN KELİMESİ", not recorded in history). Opening a word keeps the search
field focused. The open word's row has a cherry rule (`selectionMark`, via the `selectedHeadword`
environment value). Reading pages use `readingMeasure()` (620 pt centered on iPad); the headword is
84 pt there. Keys: ⌘F search, Esc clears then leaves the field, ⌘D favorite. Design by Fable.

## iPhone Duo (folding iPhone, iOS 27.1+)
Closed, the outer screen is compact width and shows the iPhone layout. Open, the inner screen is
regular width and `SearchView` shows `bookView` ("açık kitap", design by Fable): SwiftUI's
`ArrangementView` in the `.split` style, on both axes, sets the search page and the entry on either
side of the fold, so nothing is printed across it. Held with the fold lying across, the pages sit
one above the other; with the keyboard up there, they sit side by side on the upper half. The system
does all of this: don't lay out from the hinge angle (`onHingeChange` is for input only). `readsFold()`
on `RootView` finds the fold from the division `ReservedRegion` and publishes `spansFold`; iPad has
none and keeps the `NavigationSplitView`. Book pages set `isBookPage`, so they use the iPhone
measure and headword (`usesWidePage` is false). Opening a word there drops the keyboard (the screen
is short). Closing or opening the device keeps the open word (`onChange(of: sizeClass)`). The
`ArrangementView` needs `screenCanvas()`, or the gutter shows white. No UI test covers this: check
it on the iPhone Duo simulator (iOS 27 runtime) in closed, half-open and open postures.

## Apple Watch (`LugatWatch`, `LugatWatchWidgets`, shared `LugatWatchShared`)
watchOS 11+, runs without the phone, embedded in the iOS app's `Watch/` folder. It ships its own
`gts.sqlite3`, `autocomplete.json` and Source Serif 4 (no Playfair on the watch: its hairlines break
up at small sizes), and reuses `Data/` and `EntryViewModel`. Colors are fixed in `WatchPalette`
(dark page, ivory, cherry `#E08A7E`). Screens: home (word of the day, Favoriler, Ara, Son bakılanlar),
entry, search (system text input; voice search is marked "sonraki sürüm"), favorites. Complications:
circular, corner, rectangular (also the Smart Stack), inline. Build with the `LugatWatch` scheme.

## Phone ↔ Watch sync (`Data/Sync`)
Each device keeps its own SwiftData stores; `UserDataSync` (WatchConnectivity, both apps) keeps
favorites **and** history (cap 50) the same. Each side sends its whole state as the
`updateApplicationContext` payload (latest-only, delivered when the other side is next reachable,
so offline changes sync later); the receiver merges with `SyncMerge` — last writer wins per word,
removals kept as tombstones (`removedAt`), a tie goes to the removal, tombstones expire after 90
days — and sends back only if the merge differs from what it got. Stores hide tombstones; only
local changes call `onLocalChange`. Chose this over CloudKit: no iCloud container/entitlements,
works with no network. Sync is off under `-uitesting`.

## App Store (`AppStore/`)
Bundle id `com.my.lugat` and team `2ERGCGWXV3`, as the old app had: 2.0.0 ships as an update.
`MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` live once, in `project.yml`'s project settings, and
each Info.plist reads them (XcodeGen otherwise writes a literal 1.0). Raise the build number for
every upload. One `LugatApp/Shared/PrivacyInfo.xcprivacy` goes into all four bundles: no tracking,
no collected data, no required-reason API in Release (keep it that way, or declare the reason).
Store texts are in `AppStore/metadata/tr/`, the privacy policy and checklist beside them.
`Tools/app-store-screenshots.sh iphone|ipad|watch|duo` retakes the screenshots on its own
"Lügat Mağaza" simulators (Turkish, full screen iPad apps) via the `AppStoreScreenshots` UI test,
which ordinary test runs skip. For `duo` it waits while you close, then open, the hinge (simctl
can't move it; it tells the lit screen by screenshot size) and saves `outer/` and `inner/`. Open before release: the TDK data license.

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

## Feature checklist (parity target — all shipped)
- [x] Search field with live prefix autocomplete (max 10 results, de-duplicated).
- [x] Entry detail: meanings in order, examples in italics under each meaning, author name after example, properties, proverbs.
- [x] Proverb detail view (its own meaning + examples + author).
- [x] Share (word / proverb text) via the system share sheet.
- [x] Dismiss-keyboard-on-tap, focus search on launch.

## Conventions
- English identifiers in code; keep Turkish only for user-facing dictionary text and DB column names.
- One SwiftUI view per file. ViewModels are `@Observable` and `@MainActor`.
- No third-party deps except GRDB. No analytics, no network code.
- Preserve the app's Turkish UI strings (title "Lügat", etc.).

## Working agreement
- Build in **vertical slices** (see REBUILD_PLAN.md), not layer-by-layer.
- After adding/removing source files, run `xcodegen generate` in `LugatApp/` before building.
- Tests: `xcodebuild test -project LugatApp/LugatApp.xcodeproj -scheme LugatApp` on an iOS 26 sim.
  Read pass/fail from the log text, not the pipeline exit code (`| tail` masks it).
- Update this file when a decision changes. Update the plan's checkboxes as slices land.
