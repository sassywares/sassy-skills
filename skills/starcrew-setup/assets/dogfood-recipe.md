<!--
# sassywares:scaffold v1 skill=sassy-setup version=<version> date=<YYYY-MM-DD>

dogfood — this project's dogfood recipe: the stored procedure `starcrew-dogfood`
executes to prove a change works in the running product, not only in the diff.

Contract: sections of ordered, append-only steps, each carrying a `Do` and an
`Expect`, ending in one `Prove it:` step whose exit code is the verdict. The
`dogfood:` block in `.sassywares/config.yaml` points here and never restates a
step. Env var names only, never a value; no tool names — a step names a surface,
and whatever the harness has connected at run time is what satisfies it.

This file now belongs to the project. Setup wrote it once and never rewrites
it: edit it freely. Schema: starcrew-setup/references/dogfood.md
-->

# Dogfood — <project>

**Never** production. Local or staging only.

**Set up once:** <install, services to start, env files to copy; name variables,
never values>

**Reset:** <the product back to a known state — a database, a cache, a temp dir.
Never `reports/`: evidence must outlive the run that made it>

**Preview:** <what you look at once it is up — a URL, a simulator name, a window. Not the command; that is a step below.>

**Capture:** <the surface a run photographs — a page, a screen, a view. Name it, never the tool that takes the picture. Leave this out while unknown: absent means capture when the harness can; write `none — <reason>` only to refuse.>

<!--
Incomplete on purpose. starcrew-setup writes this skeleton so the shape is visible;
`starcrew-dogfood mode:discover` fills it by trying the product once and writing down
what actually worked. Until a section has a **Prove it:** step, every QA row stays
Manual.
-->

## <section> — <one line: what this proves>

1. **Do** <command or instruction>
   **Expect** <observable, checkable result>

2. **Do** <the proving command>
   **Expect** exit 0

**Prove it:** step 2 — its exit code is the verdict.
