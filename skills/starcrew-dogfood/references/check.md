---
suite: sassy-skills
artifact: reference
generated_by: starcrew-dogfood@1.0.0
---

# Mode: check — lint the setup, print the last verdict, change nothing

Read the shared sections in `SKILL.md` first. This file is the check path only, and it is four lines long for a reason.

1. **Lint.** Run the `starcrew-setup` skill's `scripts/detect.sh --root <path> --check` and report the `dogfood`, recipe, and over-quota lines verbatim.
2. **Report the last run.** Print the newest report's `status`, each section's verdict and class, and the timestamp, or that there is none. Newest is the last run directory in lexical order: the id is `YYYYMMDD-HHMMSS`, and an older directory carrying a legacy `-<label>` suffix still sorts by its 15-character prefix and counts as one run. In a `workspace`, that is per repo: one line per repo in `repos:`, the newest run in its `reports/<repo>/` bucket with its run id and verdict, `no runs` for a bucket that is empty, and `not dogfooded` for a repo declared `false` or absent from `recipes:` — the report path names the repo, so a run is never mistaken for another repo's. Read the summary only — never a step log.
3. **Name the fix, don't make it.** Drift and a missing recipe are reported with the mode that fixes them: a skeleton or a stale procedure is `mode:discover`, and a config that forbids runs is `starcrew-setup mode:init`.
4. **Write nothing.** No report directory, no recipe edit, no config edit. A check that "just fixes a line while it is there" has become a discover run without the evidence to earn it.

| Rule | Requirement |
|------|-------------|
| Check writes nothing | Verdicts come from a `run`, procedures from a `discover`, config from `starcrew-setup mode:init`. Check only reports. |
| History is a note, never drift | More run directories than `dogfood.keep` is reported with the count and exits 0; it is pruned by the next completed green run, or by hand. Failing it would let a week of runs block a close-out, and a check that deletes is a run without evidence. |
| Capture is linted, not run | `**Capture:**` must not name a capture product (Playwright, Puppeteer, Selenium, Cypress, Appium, WebDriverIO, BrowserStack, XCUITest, Maestro, Detox, a `*driver`); a generic word — browser, driver, emulator, simulator, headless, devtools, safari, chrome, firefox, webkit, MCP — is rejected only when it is the whole value (`the browser`), not when it names a surface (`the browser tab strip settings page`). `none` must carry a reason (`none — <reason>`); an absent line means capture-when-possible and is never drift. The lint is structural, and prose carries the rest — it never checks whether the harness can see the surface. |
