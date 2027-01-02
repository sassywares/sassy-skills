---
suite: sassy-skills
artifact: reference
generated_by: starcrew-handoff@1.0.0
---

# Mode: write — capture the session for a fresh one

1. **Determine the continuation goal.**
   - When the user stops after a phase and wants one next phase: the next phase that is not `Done`, with `starcrew-work <plan> mode:phase phase:<n>`. Preserve an explicitly requested ship (`mode:ship`) instead; do not turn it into one-phase work.
   - After a `starcrew-plan` run that kept the work in a brief instead of writing a plan: continue from that brief. There is no plan path, so the brief itself — goal, decisions, constraints, done-when — goes in the file.
   - Otherwise: the user's stated objective for the next session.
   - If the goal is genuinely unclear, ask. Do not fabricate a handoff.

2. **Save state before writing.** The new session sees only the file, so:
   - Update the plan's Phase tracking (and any other source-of-truth file).
   - Confirm nothing that matters exists only in this conversation.
   - Redact secrets, credentials, and unrelated personal data.

3. **Write the file** in the shape `SKILL.md` defines, one file per handoff. Create the directory with the `starcrew-setup` skill's `references/harness.md` snippet, `<purpose>` = `handoffs`, then:

   ```bash
   FILE="$DIR/$(date -u +%Y%m%dT%H%M%SZ)-<kebab-goal>-$(printf '%04x' $((RANDOM % 65536))).md"
   ```

   Fill **Done** with the *why*, not just the what: the next session reads it to understand the work, not to replay it. Keep every section short. When there is no plan file, the brief goes in the file in full — the fresh session cannot see this conversation.

4. **Hand it to the user.** Report the absolute path, then render the continuation instruction for `starcrew-handoff mode:read <absolute path>` per the `starcrew-setup` skill's `references/harness.md`.

   The file stores the portable skill name, arguments, and path as data; never hard-code another harness's command into it or print a line for a harness you are not in. Before claiming a continuation skill is available, check availability in the running harness per `references/harness.md`; if unknown or unavailable, say so without guessing. Tell the user to start a fresh session and invoke that instruction the way their harness documents; never execute the continuation automatically.

## Rules

- **Do not invent a continuation.** If the next step is a real fork with mutually exclusive options, list them under **Next steps**; do not silently pick.
- **No duplicate doc.** Write only the handoff file — no second markdown in the repo unless the user asks.
