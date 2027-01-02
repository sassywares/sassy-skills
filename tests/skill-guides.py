"""Offline guide structure and links. Humans review meaning and diagram equivalence."""

import json
import re
from collections import Counter
from functools import cache
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
GUIDES = ROOT / 'docs/skills'
INDEX = GUIDES / 'README.md'
README = ROOT / 'README.md'
REPO = json.loads((ROOT / 'package.json').read_text())['repository']['url']
PUBLIC = REPO.removeprefix('git+').removesuffix('.git') + '/blob/main/'
DOCS = ROOT / 'docs'
REFERENCE = DOCS / 'reference.md'
OVERVIEW = GUIDES / 'overview.md'
FIRST_LOOK = DOCS / 'workflows/first-look.md'
WORKFLOWS = {FIRST_LOOK, *(DOCS / 'workflows' / f'{name}.md' for name in (
    'plan-and-deliver', 'coordinate-an-initiative', 'investigate-a-bug', 'review-changes', 'resume-work'))}
PUBLIC_DOCS = {REFERENCE, DOCS / 'configuration.md', DOCS / 'terminal.md',
               DOCS / 'legacy-agents.md', DOCS / 'contributing.md'}
REQUEST = 'Explain how this project runs and show me where you found each command.'
INTERNAL = {'starcrew-cycle', 'starcrew-scout'}
FENCE = re.compile(r'^ {0,3}(`{3,}|~{3,})[ \t]*([^\n]*)\n(.*?)^ {0,3}\1[ \t]*$', re.M | re.S)


def require(condition, message):
    if not condition:
        raise SystemExit(f'FAIL: {message}')


def repository_path(path, root=ROOT):
    # Check components before following links, including before globbing page directories.
    require(path.is_relative_to(root), f'outside repository: {path}')
    current = root
    for part in path.relative_to(root).parts:
        if part == '..':
            require(current != root, f'outside repository: {path}')
            current = current.parent
        else:
            current /= part
            require(not current.is_symlink(), f'symlink in page path: {current}')
    return current


@cache
def read_page(path, root=ROOT):
    page = repository_path(path, root)
    require(page.is_file(), f'missing page: {page.relative_to(root)}')
    return page.read_text()


# Match the earliest opener: a comment inside code is literal, and code inside
# a comment must not keep the rest of that comment visible.
INLINE = r'(?P<ticks>`+)(?!`)[^\n]+?(?<!`)(?P=ticks)(?!`)'
MARKUP = re.compile(FENCE.pattern + '|' + INLINE + r'|(?P<comment><!--.*?(?:-->|\Z))', FENCE.flags)


def visible(text):
    return MARKUP.sub(lambda m: ' ' if m['comment'] else m[0], text)


def prose(source):
    return FENCE.sub('', visible(source))


# Deliberately narrow Markdown: one-line labels and destinations, optional titles,
# and full, collapsed or shortcut references. Don't silently skip unfamiliar syntax.
DESTINATION = r'''(?P<href>[^\s()<>\[\]]+)(?:[ \t]+(?:"[^"\n]*"|'[^'\n]*'|\([^()\n]*\)))?'''
DEFINITION = re.compile(r'^ {0,3}\[([^\[\]\n]+)\]:[ \t]*' + DESTINATION + r'[ \t]*$', re.M)
LINK = re.compile(r'(?P<image>!)?\[(?P<label>[^\[\]\n]+)\]'
                  r'(?:\([ \t]*' + DESTINATION + r'[ \t]*\)|\[(?P<ref>[^\[\]\n]*)\]|(?![\[(]))')


def links(path, source):
    text = re.sub(INLINE, 'code', prose(source))
    references = {}
    hrefs = []

    def key(label):
        return ' '.join(label.split()).casefold()

    def define(match):
        label = key(match[1])
        require(label not in references, f'{path.name}: duplicate reference {label}')
        references[label] = match['href']
        return ''

    def collect(match):
        require(match['label'].strip(), f'{path.name}: empty link label')
        label = key(match['ref'] or match['label'])
        href = match['href'] or references.get(label)
        require(href, f'{path.name}: undefined reference or unsupported link {match[0]}')
        if not match['image']:
            hrefs.append(href)
        return ''

    rest = LINK.sub(collect, DEFINITION.sub(define, text))
    require('[' not in rest and ']' not in rest, f'{path.name}: unsupported Markdown link syntax')
    return hrefs


@cache
def anchors(path):
    text = prose(read_page(path))
    generated = set()
    for heading in re.findall(r'^#{1,6}[ \t]+(.+)$', text, re.M):
        title = LINK.sub(lambda match: match['label'], heading)
        slug = re.sub(r'[^\w\- ]', '', title.lower()).replace(' ', '-')
        unique, n = slug, 0
        while unique in generated:
            n += 1
            unique = f'{slug}-{n}'
        generated.add(unique)
    return generated | set(re.findall(r'''<(?:a|[^\s<>]+)\s+[^>]*?\b(?:name|id)=["']([^"']+)["']''', text))


roster = (ROOT / 'skills/starcrew-setup/assets/roster').read_text().splitlines()
require(Counter(roster) == Counter(p.parent.name for p in (ROOT / 'skills').glob('*/SKILL.md')),
        'roster must match the public skills with no duplicates')
expected = {GUIDES / f'{name.removeprefix("starcrew-")}.md': name for name in roster}
actual = set(repository_path(GUIDES).glob('*.md')) - {INDEX}


def check_inventory(files):
    missing = set(expected) - files
    extra = files - set(expected)
    require(not missing and not extra,
            f'docs/skills differ from roster: missing {sorted(p.name for p in missing)}; '
            f'extra {sorted(p.name for p in extra)}')


check_inventory(actual)


# The shipped examples use named requests, not CLI commands. Keep fenced examples
# in this scan; match whole identities, not machine keys like sassy-worktree-copy.
LEGACY = {name.replace('starcrew-', 'sassy-', 1) for name in roster}
NAME = re.compile(r'(?<![\w-])(?:starcrew|sassy)-[a-z0-9]+(?:-[a-z0-9]+)*(?![\w-])')


EMPHASIS = re.compile(r'(?<!\w)(\*{1,3}|_{1,3})(\S.*?)\1(?!\w)')


def check_names(page, text):
    for number, line in enumerate(visible(text).splitlines(), 1):
        line = EMPHASIS.sub(r'\2', line)
        for match in NAME.finditer(line):
            name = match[0]
            before = line[:match.start()]
            if name in LEGACY:
                # Permit explicitly identified old names and versioned provenance,
                # not a whole paragraph or fence just because it mentions history.
                if re.search(r'(?i)\b(?:legacy|historical|formerly|old)(?: skill| name)?[: ]+`?$', before):
                    continue
                if before.endswith('generated_by: ') and line[match.end():].startswith('@'):
                    continue
                require(False, f'{page.relative_to(ROOT)}:{number}: stale skill {name}')
            if name.startswith('starcrew-') and re.search(r'(?:^|[\s`])/?$', before):
                if re.match(r'\.[a-z]+\b', line[match.end():]):  # contributor test filenames
                    continue
                if (page == DOCS / 'contributing.md' and name == 'starcrew-publish'
                        and before.endswith('GitHub’s protected `')
                        and re.match(r'` environment\b', line[match.end():])):
                    continue
                require(name in roster, f'{page.relative_to(ROOT)}:{number}: unknown skill {name}')
                if re.search(r'(?i)(?:/|\b(?:use|invoke|run) +`?)$', before) or line.startswith('>'):
                    require(name not in INTERNAL, f'{page.relative_to(ROOT)}:{number}: internal skill request {name}')


def check_request(page, body, skill=None):
    prompts = re.findall(r'^> +(.+)$', body, re.M)
    require(any(re.search(r'[a-zA-Z]', prompt) for prompt in prompts),
            f'{page.relative_to(ROOT)}: missing quoted agent request')
    if page in {OVERVIEW, FIRST_LOOK}:
        require(REQUEST in prompts, f'{page.relative_to(ROOT)}: stale Overview example')
    elif skill:
        require(any(skill in NAME.findall(EMPHASIS.sub(r'\2', prompt)) for prompt in prompts),
                f'{page.relative_to(ROOT)}: expected request for {skill}')

sections = ['When to use it', 'What you get', 'What happens', 'What changes and when it asks',
            'If it goes wrong', 'Related workflows and skills']


def check_guide(page, skill, source):
    text = prose(source)
    parts = re.split(r'^## (.+)\n', text, flags=re.M)
    wanted = sections.copy()
    if skill not in INTERNAL:
        wanted.insert(2, 'Try it')
    require(parts[1::2] == wanted and all(body.strip() for body in parts[2::2]),
            f'{page.name}: expected nonempty guide sections {wanted}')
    require(f'`{skill}`' in parts[2], f'{page.name}: missing matching public skill name {skill}')
    if skill in INTERNAL:
        require(not re.search(r'^>', text, re.M), f'{page.name}: internal skill request')
    else:
        check_request(page, parts[parts.index('Try it') + 1], skill)


# Check only the Mermaid dialect used here: one flowchart edge per line, with
# named rectangles/decisions and optional edge labels. This is not a renderer.
NODE = r'(\w+)(\[[^\[\]\n]+\]|\{[^{}\n]+\})?'
EDGE = re.compile(NODE + r'\s+-->(?:\|[^|]+\|)?\s+' + NODE)


def check_diagrams(page, source, count):
    path = page.relative_to(ROOT)
    diagrams = [m for m in FENCE.finditer(visible(source)) if m[2].strip() == 'mermaid']
    require(len(diagrams) == count, f'{path}: expected {count} Mermaid diagrams')
    for diagram in diagrams:
        lines = [s.strip() for s in diagram[3].splitlines() if s.strip()]
        require(len(lines) > 1 and re.fullmatch(r'flowchart (LR|TD|TB|RL|BT)', lines[0]),
                f'{path}: missing flowchart or edges')
        nodes, defined = set(), set()
        for line in lines[1:]:
            edge = EDGE.fullmatch(line)
            require(edge, f'{path}: malformed diagram edge: {line}')
            for node, label in (edge.groups()[:2], edge.groups()[2:]):
                nodes.add(node)
                if label and label[1:-1].strip():
                    defined.add(node)
        require(nodes == defined, f'{path}: undefined diagram nodes {sorted(nodes - defined)}')
        # Workflows narrate the steps before the diagram; reference sections after it.
        before, after = diagram.string[:diagram.start()], diagram.string[diagram.end():]
        adjacent = re.split(r'^#{1,6} .+$', after if page == REFERENCE else before, flags=re.M)
        explanation = prose(adjacent[0] if page == REFERENCE else adjacent[-1])
        require(re.search(r'^(?!>).*\w+ +\w+', explanation, re.M),
                f'{path}: missing diagram text equivalent in the same section')


def check_examples(page, source):
    check_names(page, source)
    if page == README:
        check_diagrams(page, source, 0)
        section = re.search(r'^### Try Overview\n(.*?)(?=^#|\Z)', visible(source), re.M | re.S)
        require(section and 'coding agent' in section[1] and
                ('text', REQUEST) in [(m[2], m[3].strip()) for m in FENCE.finditer(section[1])],
                'README.md: missing or stale Overview example for the coding agent')
    elif page in expected:
        check_guide(page, expected[page], source)
    elif page in WORKFLOWS:
        section = re.search(r'^## Ask your coding agent\n(.*?)(?=^## |\Z)', prose(source), re.M | re.S)
        require(section, f'{page.name}: missing agent example section')
        check_request(page, section[1])
        check_diagrams(page, source, 1)
    elif page == REFERENCE:
        check_diagrams(page, source, 3)
        require(any(m[2] == 'text' and m[3].startswith('/starcrew-') for m in FENCE.finditer(visible(source))),
                'docs/reference.md: missing agent example')
    elif page == DOCS / 'terminal.md':
        require(any(m[2] == 'bash' and 'starcrew ' in m[3] for m in FENCE.finditer(visible(source))),
                'docs/terminal.md: missing CLI example')


require(PUBLIC == 'https://github.com/sassywares/starcrew/blob/main/', 'package.json: unexpected repository URL')
published = links(README, read_page(README))
require(published.count(PUBLIC + 'docs/skills/README.md') == 1,
        'README must link once to the published index (the index is not in npm)')
for page in sorted(PUBLIC_DOCS | WORKFLOWS | {OVERVIEW}):
    url = PUBLIC + page.relative_to(ROOT).as_posix()
    require(any(href.partition('#')[0] == url for href in published), f'README.md: missing {url}')


def check_page(page, source):
    destinations = []
    for href in links(page, source):
        url = urlsplit(href)
        if href.startswith(PUBLIC):
            target = ROOT / unquote(url.path.removeprefix(urlsplit(PUBLIC).path))
        elif url.scheme or url.netloc:
            if url.hostname in {'github.com', 'raw.githubusercontent.com'}:
                require(not re.match(r'^/sassywares/(?:starcrew|sassy-skills)/', url.path, re.I),
                        f'{page.relative_to(ROOT)}: expected rendered repository URL {PUBLIC}… not {href}')
            continue  # External resources are not fetched in this test.
        else:
            target = page.parent / unquote(url.path) if url.path else page
            require(page != README or not url.path,
                    f'README needs a public URL for {href}; it also ships without docs')
        target = repository_path(target)
        require(target.is_file(),
                f'{page.relative_to(ROOT)}: missing repository destination {href}')
        require(not url.fragment or unquote(url.fragment) in anchors(target),
                f'{page.relative_to(ROOT)}: missing anchor in {href}')
        destinations.append(target)
    if page == INDEX:
        indexed = Counter(p.name for p in destinations if p.parent == GUIDES and p != INDEX)
        wanted = Counter(p.name for p in expected)
        require(indexed == wanted, f'docs/skills/README.md: index must link to every roster guide exactly once; '
                f'missing {list(wanted - indexed)}, duplicate or extra {list(indexed - wanted)}')
    return len(destinations)


pages = {README, INDEX, DOCS / 'concepts.md', *actual, *PUBLIC_DOCS, *WORKFLOWS,
         *repository_path(DOCS / 'workflows').glob('*.md')}
checked = 0
for page in sorted(pages):
    source = read_page(page)
    check_examples(page, source)
    checked += check_page(page, source)

# Mutate disposable fixtures, never the checkout.
def rejects(failure, check, *args):
    try:
        check(*args)
    except SystemExit as error:
        require(failure in str(error), f'unexpected mutation failure: {error}')
    else:
        require(False, f'mutation escaped detection: {failure}')


with TemporaryDirectory() as tmp:
    root = Path(tmp).resolve() / 'repo'
    root.mkdir()
    outside = root.parent / 'outside'
    outside.mkdir()
    # Invalid text makes an accidental read fail before the expected rejection.
    (outside / 'page.md').write_bytes(b'\xff')
    (root / 'page.md').symlink_to(outside / 'page.md')
    (root / 'docs').symlink_to(outside, target_is_directory=True)
    rejects('symlink in page path', read_page, root / 'page.md', root)
    rejects('symlink in page path', read_page, root / 'docs/page.md', root)

sample, *others = sorted(expected)
label, href = expected[sample], sample.name
rest = '\n'.join(f'[{expected[p]}]({p.name})' for p in others)
for replacement, failure in [
    (f'<!--\n[{label}]({href})\n-->', 'index must link'),
    (f'[{label}]({href})\n[{label}]({href})', 'index must link'),
    (f'[<!-- {label} -->]({href})', 'empty link label'),
    (f'[{label}](missing-guide.md "Title")', 'missing repository destination'),
    (f'[{label}][]\n\n[{label}]: missing-guide.md', 'missing repository destination'),
    (f'[{label}]\n\n[{label}]: missing-guide.md', 'missing repository destination'),
    (f'[{label}][example]\n\n[example]: {href}#missing-anchor "Title"', 'missing anchor'),
    (f'[{label}](<missing-guide.md>)', 'unsupported Markdown link syntax'),
    (f'[{label}]({href} "Title")', None),
    (f'[{label}][example]\n\n[example]: {href} "Title"', None),
]:
    variant = rest + '\n' + replacement
    if failure:
        rejects(failure, check_page, INDEX, variant)
    else:
        check_page(INDEX, variant)

for code in ('`<!--`', '```text\n<!--\n```', '~~~\n<!--\n~~~'):
    rejects('missing repository destination', check_page, FIRST_LOOK, f'{code}\n[broken](missing-guide.md)')

rejects("missing ['overview.md']", check_inventory, actual - {OVERVIEW})
rejects('missing anchor', check_page, README, f'[broken]({PUBLIC}docs/reference.md#missing-anchor)')
rejects('rendered repository URL', check_page, README, f'[raw]({PUBLIC.replace("/blob/", "/raw/")}docs/reference.md)')
rejects('stale Overview example', check_examples, README, read_page(README).replace(REQUEST, 'Outdated prompt'))
rejects('missing quoted agent request', check_request, OVERVIEW, 'Example removed.')
rejects('expected request for starcrew-plan', check_request, GUIDES / 'plan.md', '> Use starcrew-work.', 'starcrew-plan')
rejects('stale skill', check_names, INDEX, 'Use `sassy-work` now.')
rejects('stale skill', check_names, REFERENCE, '```text\n/sassy-plan Add invitations\n```')
rejects('internal skill request', check_names, FIRST_LOOK, '> Use starcrew-cycle for this task.')
rejects('internal skill request', check_names, FIRST_LOOK, '> **/starcrew-cycle**')
rejects('unknown skill', check_names, FIRST_LOOK, '> **starcrew-unknown**')
rejects('unknown skill starcrew-bogus', check_names, DOCS / 'contributing.md',
        'Verify GitHub’s protected `starcrew-bogus` environment.')
rejects('unknown skill starcrew-publish', check_names, DOCS / 'contributing.md',
        'Verify GitHub’s protected `starcrew-publish` environment. Run `/starcrew-publish`.')
rejects('unknown skill starcrew-publish', check_names, FIRST_LOOK, '> Use `starcrew-publish`.')
rejects('internal skill request', check_names, FIRST_LOOK, '> Use _starcrew-scout_ now.')
rejects('malformed diagram edge', check_examples, FIRST_LOOK, read_page(FIRST_LOOK).replace('-->', '->', 1))
rejects('missing diagram text', check_diagrams, FIRST_LOOK, '```mermaid\nflowchart LR\nA[Start] --> B[Stop]\n```', 1)
check_names(REFERENCE, 'Historical: `sassy-plan`. `SASSY_CLI`, `sassy-worktree-copy`, `generated_by: sassy-work@1.0`.')

print(f'PASS: {len(expected)} roster guides indexed exactly once; {checked} repository links checked')
