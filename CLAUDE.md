# Sleepknoiz

Native iOS sleep-sounds app (Swift 6, SwiftUI, iOS 17+, no third-party deps).

**Start of every session:** read `docs/PLAN.md` §13 (progress + decision log), then only the plan sections the next step needs. Per step: build, test, commit, tick §13 with a short note.

- IDs, prices and visual style are decided (PLAN §12). For other choices, follow the plan's recommendation and log it in §13; ask only if truly blocked.
- User-facing strings only via `Localizable.xcstrings` (en + fr).
- Every bundled sound needs a row in `docs/SOUND_LICENSES.md`.
- After each feature: a three-line "test on your iPhone" summary.
- Commit directly on `main`. Bundle prefix `com.yourwebsquad`, Team `G3W725JXPX`.
- Visual direction: Graphite (cool neutrals, accent white in dark / deep slate in light; replaced Ember on 2026-12-08, see PLAN §13). The UI must look premium, not cheap.
