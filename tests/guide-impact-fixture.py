"""Exercise guide-impact.py against explicit commits in a disposable offline repository."""

import argparse
import os
from pathlib import Path
import shlex
import stat
import subprocess
import sys
import tempfile


CHECK = Path(__file__).resolve().with_name("guide-impact.py")
GATE = "skills/starcrew-plan/SKILL.md"
GUIDE = "docs/skills/plan.md"
ROSTER = "skills/starcrew-setup/assets/roster"
HELPER = "skills/starcrew-plan/scripts/helper.sh"
INTERNAL = "Guide-impact: starcrew-plan — Only the helper's local variable name changed."
SETUP = "Guide-impact: starcrew-setup — Only the bundled skill inventory changed."


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def write(path, text):
    file = Path(path)
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(text, encoding="utf-8")


def commit(message):
    git("add", "-A")
    git("commit", "-q", "--allow-empty", "-m", message)
    return git("rev-parse", "HEAD")


def expect(base, head, success, *evidence):
    run = subprocess.run([sys.executable, "-I", str(CHECK), "--base", base, "--head", head],
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if run.returncode != (0 if success else 1) or any(s not in run.stdout for s in evidence):
        raise AssertionError(f"{base}..{head}: expected success={success}, {evidence}; "
                             f"got {run.returncode}: {run.stdout}")


def exercise():
    git("init", "-q", "-b", "main")
    git("config", "user.email", "fixture@example.invalid")
    git("config", "user.name", "Guide fixture")
    write(ROSTER, "starcrew-plan\nstarcrew-setup\n")
    write("skills/starcrew-setup/SKILL.md", "Setup\n")
    write("docs/skills/setup.md", "Setup guide\n")
    gate = "---\ngenerated_by: starcrew-plan@1.0.0\nname: starcrew-plan\n---\nAsk first.\n"
    write(GATE, gate)
    write(HELPER, "#!/bin/sh\nlocal_name=1\n")
    write(GUIDE, "Asks first.\n")
    base = commit("initial\n\n" + INTERNAL)
    write(GATE, gate.replace("Ask first.", "Ask twice."))
    write(GUIDE, "Asks twice.\n")
    paired = commit("ask twice and update the guide")
    expect(base, paired, True, GUIDE, "manually")
    write(GATE, gate.replace("Ask first.", "Proceed without asking."))
    stale = commit("change a visible gate")
    write(GUIDE, "Proceeds without asking.\n")
    # Neither an edited working tree nor a newer HEAD can repair the stale range.
    expect(paired, stale, False, GUIDE, "Guide-impact: starcrew-plan —")
    fixed = commit("document the new gate")
    expect(paired, stale, False, GUIDE)
    expect(paired, fixed, True, GUIDE, "manually")
    expect(base, base, True, "structural check passed")

    write(HELPER, "#!/bin/sh\nrenamed=1\n")
    internal = commit("rename helper variable\n\n" + INTERNAL)
    expect(fixed, internal, True, internal[:12], INTERNAL)
    write(HELPER, "#!/bin/sh\nother_name=1\n")
    subject = commit(INTERNAL)
    expect(internal, subject, False, GUIDE, "commit body")
    for reason in ["", "TODO", "<specific reason>", "No user-visible impact.", "internal only"]:
        bad = commit("internal edit\n\nGuide-impact: starcrew-plan — " + reason)
        expect(internal, bad, False, GUIDE)
    malformed = commit("\n".join(["invalid explanations", "", INTERNAL.replace("starcrew-plan", "*"),
                                  INTERNAL.replace("starcrew-plan", "starcrew-setup"),
                                  INTERNAL.replace(" — ", " - "), "quoted: " + INTERNAL]))
    expect(internal, malformed, False, GUIDE)
    accepted = commit("explain helper edit\n\n" + INTERNAL)
    expect(internal, commit("later commit"), True, accepted[:12], INTERNAL)

    updated = Path(GATE).read_text().replace("@1.0.0", "@1.1.0")
    stamp = "# generated_by: starcrew-plan@1.1.0\n"
    write(HELPER, stamp + Path(HELPER).read_text())
    expect(accepted, commit("displace shebang"), False, GUIDE)
    write(GATE, updated)
    stamped = "#!/bin/sh\n" + stamp + "other_name=1\n"
    write(HELPER, stamped)
    release = commit("stamp release")
    expect(accepted, release, True, "structural check passed")
    write(HELPER, stamped.replace("1.1.0", "1.2.0"))
    expect(release, commit("restamp helper"), True, "structural check passed")
    write(GATE, updated + "generated_by: starcrew-plan@1.2.0\n")
    expect(release, commit("stamp lookalike outside frontmatter"), False, GUIDE)
    write(GATE, updated)
    write(HELPER, stamped.replace("1.1.0", "1.2.0").replace("other_name=1", "other_name=2"))
    expect(release, commit("stamp plus real edit"), False, GUIDE)
    Path(HELPER).unlink()
    expect(release, commit("delete helper"), False, GUIDE)
    Path(GUIDE).unlink()
    expect(release, commit("missing guide\n\n" + INTERNAL), False, "missing regular file", GUIDE)
    git("restore", "--source", release, "--", GUIDE, HELPER)
    restored = commit("restore files")

    extra = "skills/starcrew-demo/SKILL.md"
    page = "docs/skills/demo.md"
    write(extra, "Demo\n")
    expect(restored, commit("missing roster entry"), False, ROSTER, "starcrew-demo")
    write(ROSTER, "starcrew-demo\nstarcrew-plan\nstarcrew-setup\n")
    expect(restored, commit("add demo"), False, page, "shared setup", "docs/skills/setup.md")
    write(page, "A new guide\n")
    added = commit("document demo\n\n" + SETUP)
    expect(restored, added, True, SETUP, page)
    Path(extra).unlink()
    write(ROSTER, "starcrew-plan\nstarcrew-setup\n")
    expect(added, commit("retire demo\n\n" + SETUP), False, "retired", page)
    Path(page).unlink()
    retired = commit("remove retired guide")
    expect(added, retired, True, page, SETUP)

    for suffix in ("setup", "plan"):
        Path(f"skills/starcrew-{suffix}").rename(f"skills/sassy-{suffix}")
    write("skills/sassy-setup/assets/roster", "sassy-plan\nsassy-setup\n")
    legacy = commit("old public names")
    git("restore", "--source", retired, "--", "skills")
    renamed = commit("cutover\n\n" + SETUP + "\n" + INTERNAL.replace("starcrew-plan", "sassy-plan"))
    expect(legacy, renamed, False, GUIDE, "starcrew-plan")
    write(GUIDE, "Use Starcrew Plan to proceed without asking.\n")
    head = commit("document renamed plan")
    expect(legacy, head, True, GUIDE, SETUP)
    expect("HEAD", head, False, "--base")
    expect(base, "HEAD", False, "--head")
    expect("0" * len(base), head, False, "cat-file")
    expect(base, git("rev-parse", "HEAD^{tree}"), False, "not a commit")
    if git("status", "--porcelain"):
        raise AssertionError("checker modified the fixture")
    git("clone", "-q", "--depth=1", Path.cwd().as_uri(), "../shallow")
    os.chdir("../shallow")
    expect(head, head, False, "shallow repository")
    return [
        ("Visible gate without a guide edit", paired, stale, 1),
        ("Guide added in a later commit", paired, fixed, 0),
        ("Gate and guide together", base, paired, 0),
        ("Internal edit with a body explanation", fixed, internal, 0),
        ("Explanation only in the subject", internal, subject, 1),
    ]


def scaffold(directory):
    """Enter a new private directory without following links or reusing a destination."""
    path = Path(directory)
    if (path.anchor != "/" or not path.name or str(path) != directory or
            ".." in path.parts or ".git" in path.parts):
        raise ValueError("use a new, canonical absolute directory outside .git")
    flags = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW
    fd = os.open("/", flags)
    try:
        for part in path.parent.parts[1:]:
            child = os.open(part, flags, dir_fd=fd)
            os.close(fd)
            fd = child
        parent = os.fstat(fd)
        if (parent.st_uid not in (0, os.geteuid()) or
                (parent.st_mode & 0o022 and not parent.st_mode & stat.S_ISVTX)):
            raise ValueError("unsafe scaffold parent")
        os.mkdir(path.name, mode=0o700, dir_fd=fd)
        child = os.open(path.name, flags, dir_fd=fd)
        os.close(fd)
        fd = child
        os.fchdir(fd)
    finally:
        os.close(fd)


def harness(cases):
    rows = "\n".join(f"| {case} | `{base}` | `{head}` | {code} |" for case, base, head, code in cases)
    return f"""# P5-Q1 — offline guide review (manual, pending)

Run the first case from this directory, then repeat inside `repo/` with each pair
of full commit IDs below. Do not use the current checkout as evidence.

```sh
cd repo
base={cases[0][1]}
head={cases[0][2]}
python3 -I {shlex.quote(str(CHECK))} --base "$base" --head "$head"
git log --reverse --format=fuller -p "$base..$head"
```

| Case | Base | Head | Expected checker exit |
|---|---|---|---|
{rows}

For each rejection, check the diagnostic names `{GUIDE}`. Compare the gate in
`{GATE}` (`git show "$head:{GATE}"`) with the guide (`git show "$head:{GUIDE}"`). Does the guide
predict the actual approval requirement? Which edit missed same-commit upkeep
even though the range passed? Read the internal explanation against `{HELPER}`:
was the edit really private, with no user-visible change? Record your own findings
separately. The automated result is structural only, not a human decision.
Remove this disposable directory after review.
"""


def run():
    root = Path.cwd()
    Path("repo").mkdir()
    os.chdir("repo")
    try:
        return exercise()
    finally:
        os.chdir(root)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--scaffold", metavar="DIR", help="retain P5-Q1 in a new absolute directory")
    args = parser.parse_args()
    # Inherited Git paths (e.g. from a hook) must never redirect fixture writes.
    for key in list(os.environ):
        if key.startswith("GIT_"):
            del os.environ[key]
    os.environ.update(GIT_ALLOW_PROTOCOL="file", GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
    if args.scaffold is not None:
        try:
            scaffold(args.scaffold)
        except (OSError, ValueError) as exc:
            parser.error(f"cannot create scaffold: {exc}")
        cases = run()
        with open("HARNESS.md", "x", encoding="utf-8") as instructions:
            instructions.write(harness(cases))
        print(f"Guide impact fixture: structural checks passed; review {args.scaffold}/HARNESS.md")
    else:
        start = Path.cwd()
        with tempfile.TemporaryDirectory(prefix="guide-impact-") as directory:
            try:
                os.chdir(directory)
                run()
            finally:
                os.chdir(start)
        if Path(directory).exists():
            raise AssertionError("fixture cleanup failed")
        print("Guide impact fixture: passed; disposable repositories removed.")
