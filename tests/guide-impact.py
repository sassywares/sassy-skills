"""Require guide changes or reviewable commit explanations between two Git trees."""

import argparse
import os
from pathlib import PurePosixPath
import re
import subprocess
import sys


NAME = r"(?:starcrew|sassy)-[a-z0-9]+(?:-[a-z0-9]+)*"
REGULAR = {"100644", "100755"}


def git(*args):
    # Plumbing only: no checkout, diff drivers, lazy fetches or replacement objects.
    return subprocess.check_output(
        ["git", "--no-pager", "--no-replace-objects", *args],
        env=dict(os.environ, GIT_ALLOW_PROTOCOL="", GIT_NO_LAZY_FETCH="1",
                 GIT_OPTIONAL_LOCKS="0"),
    )


def snapshot(label, commit, width):
    if not re.fullmatch(rf"[0-9a-fA-F]{{{width}}}", commit):
        raise ValueError(f"--{label} requires a full {width}-digit hexadecimal commit ID")
    if git("cat-file", "-t", commit) != b"commit\n":
        raise ValueError(f"--{label} {commit} is not a commit")
    tree = {}
    skills = {}
    for entry in git("ls-tree", "--full-tree", "-rz", commit, "--", "skills", "docs/skills").split(b"\0"):
        if not entry:
            continue
        meta, path = entry.split(b"\t", 1)
        mode, _, oid = meta.decode("ascii").split()
        path = os.fsdecode(path)
        tree[path] = mode, oid
        if path.startswith("skills/"):
            name = path.split("/")[1]
            if not re.fullmatch(NAME, name):
                raise ValueError(f"{label}: unrecognized skill path {path!r}")
            suffix = name.split("-", 1)[1]
            if skills.setdefault(suffix, name) != name:
                raise ValueError(f"{label}: two skills map to docs/skills/{suffix}.md")

    if skills:
        roster = f"skills/{skills.get('setup', 'starcrew-setup')}/assets/roster"
        if roster not in tree or tree[roster][0] not in REGULAR:
            raise ValueError(f"{label}: missing regular file {roster}")
        names = git("cat-file", "blob", tree[roster][1]).decode().splitlines()
        if sorted(names) != sorted(skills.values()):
            diff = set(names).symmetric_difference(skills.values())
            raise ValueError(f"{label}: {roster} disagrees with skills/: {sorted(diff) or 'duplicate entry'}")
        for name in names:
            path = f"skills/{name}/SKILL.md"
            if path not in tree or tree[path][0] not in REGULAR:
                raise ValueError(f"{label}: missing regular file {path}")
    return tree, skills


def restamp(path, before, after):
    """Only a release header insertion or version replacement; preserve every other byte."""
    if not before or not after or before[0] != after[0] or after[0] not in REGULAR:
        return False
    _, name, *dirs, filename = path.split("/")
    if set(dirs) & {"assets", "vendor", "node_modules", "dist", "build"}:
        return False
    ext = PurePosixPath(filename).suffix.lower()
    old, new = [git("cat-file", "blob", obj[1]).split(b"\n") for obj in (before, after)]
    if ext == ".md":
        prefix = b""
        if new[0].rstrip(b"\r") != b"---":
            return False
        end = next((i for i, line in enumerate(new[1:], 1) if line.strip() == b"---"), 0)
        candidates = range(1, end)
    else:
        # An insertion must not displace the original interpreter directive.
        shebang = old[0].startswith(b"#!")
        if ext in {".js", ".mjs", ".cjs", ".ts", ".mts", ".cts"}:
            prefix = b"// "
        elif ext in {".sh", ".bash", ".zsh", ".py", ".rb", ".pl", ".php", ".yml", ".yaml", ".toml"} or (not ext and shebang):
            prefix = b"# "
        else:
            return False
        candidates = [1 if shebang else 0]
    stamp = prefix + rb"generated_by: " + name.encode() + rb"@\d+\.\d+\.\d+(?:-[\w.-]+)?"
    for i in candidates:
        if i >= len(new) or not re.fullmatch(stamp, new[i].removesuffix(b"\r")):
            continue
        if len(new) == len(old) + 1 and i == candidates[0]:
            return old == new[:i] + new[i + 1:]
        # A first Starcrew release can replace the inherited Sassy stamp.
        previous = stamp.replace(b"starcrew-", b"(?:starcrew|sassy)-")
        if i < len(old) and re.fullmatch(previous, old[i].removesuffix(b"\r")):
            return old[:i] == new[:i] and old[i + 1:] == new[i + 1:]
    return False


def explanations(base, head):
    result = {}
    for commit in git("rev-list", f"{base}..{head}").decode("ascii").splitlines():
        message = git("cat-file", "commit", commit).partition(b"\n\n")[2]
        body = message.partition(b"\n\n")[2]
        for line in body.decode(errors="surrogateescape").split("\n"):
            match = re.fullmatch(rf"Guide-impact: ({NAME}) — (\S.*)", line)
            if not match or not line.isprintable() or line != line.rstrip():
                continue
            name, reason = match.groups()
            # Reject obvious filler. Reviewers still decide whether a reason is true.
            words = set(re.findall(r"\w+", reason.casefold()))
            if (len(words) < 3 or reason.startswith("<") or
                    re.search(r"\b(todo|tbd|fixme|placeholder|xxx|lorem ipsum|fill this in)\b", reason, re.I) or
                    words <= {"no", "not", "none", "n", "a", "user", "visible", "facing",
                              "impact", "effect", "change", "changes", "internal", "only", "applicable",
                              "guide", "docs", "needed", "update", "required", "behavior", "reason",
                              "specific", "here", "to", "this", "skill", "is", "there", "are"}):
                continue
            result.setdefault(name, f"{commit[:12]} {line}")
    return result


def check(base, head):
    if git("rev-parse", "--is-shallow-repository") != b"false\n":
        raise ValueError("full history required; shallow repository")
    width = {b"sha1\n": 40, b"sha256\n": 64}[git("rev-parse", "--show-object-format")]
    old, previous = snapshot("base", base, width)
    new, current = snapshot("head", head, width)
    reasons = explanations(base, head)
    changed = set()
    for path in old.keys() | new.keys():
        if path.startswith("skills/") and old.get(path) != new.get(path):
            if not restamp(path, old.get(path), new.get(path)):
                changed.add(path.split("/")[1].split("-", 1)[1])

    errors = []
    for suffix in sorted(changed):
        name = current.get(suffix) or previous[suffix]
        guide = f"docs/skills/{suffix}.md"
        if suffix == "setup":
            print("Review shared setup effects on other guides and workflows too.")
        if suffix not in current and guide in new:
            errors.append(f"{name} retired: remove {guide}")
        elif suffix in current and (guide not in new or new[guide][0] not in REGULAR):
            errors.append(f"{name}: missing regular file {guide}")
        elif old.get(guide, (None, None))[1] != new.get(guide, (None, None))[1]:
            print(f"{name}: changed {guide}")
        elif name in reasons:
            print(reasons[name])
        else:
            errors.append(f"{name}: change {guide} or add a commit body line in this range:\n"
                          f"Guide-impact: {name} — <specific reason>")
    for error in errors:
        print(error, file=sys.stderr)
    if not errors:
        print("Guide impact: structural check passed. Review guide accuracy and explanations manually.")
    return int(bool(errors))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", required=True)
    parser.add_argument("--head", required=True)
    args = parser.parse_args()
    try:
        sys.exit(check(args.base, args.head))
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        sys.exit(f"Guide impact: {exc}")
