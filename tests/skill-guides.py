"""Offline structural proof of guide coverage and repository-owned Markdown links."""

import json
import re
from collections import Counter
from pathlib import Path
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
GUIDES = ROOT / 'docs/skills'
INDEX = GUIDES / 'README.md'
README = ROOT / 'README.md'
REPO = json.loads((ROOT / 'package.json').read_text())['repository']['url']
PUBLIC = REPO.removeprefix('git+').removesuffix('.git') + '/blob/main/'


def require(condition, message):
    if not condition:
        raise SystemExit(f'FAIL: {message}')


def prose(path, source=None):
    # Neither fenced examples nor HTML comments are rendered navigation or headings.
    text = re.sub(r'^ {0,3}(`{3,}|~{3,})[^\n]*\n.*?^ {0,3}\1[ \t]*$', '',
                  path.read_text() if source is None else source, flags=re.M | re.S)
    return re.sub(r'<!--.*?(?:-->|\Z)', ' ', text, flags=re.S)


# Deliberately narrow Markdown: one-line labels and destinations, optional titles,
# and full, collapsed or shortcut references. Don't silently skip unfamiliar syntax.
DESTINATION = r'''(?P<href>[^\s()<>\[\]]+)(?:[ \t]+(?:"[^"\n]*"|'[^'\n]*'|\([^()\n]*\)))?'''
DEFINITION = re.compile(r'^ {0,3}\[([^\[\]\n]+)\]:[ \t]*' + DESTINATION + r'[ \t]*$', re.M)
LINK = re.compile(r'(?P<image>!)?\[(?P<label>[^\[\]\n]+)\]'
                  r'(?:\([ \t]*' + DESTINATION + r'[ \t]*\)|\[(?P<ref>[^\[\]\n]*)\]|(?![\[(]))')


def links(path, source=None):
    text = re.sub(r'(`+)[^`\n]+\1', 'code', prose(path, source))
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


def anchors(path):
    text = prose(path)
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
actual = set(GUIDES.glob('*.md')) - {INDEX}
require(set(expected) == actual,
        f'guide files differ from roster: missing {sorted(p.name for p in expected.keys() - actual)}; '
        f'extra {sorted(p.name for p in actual - expected.keys())}')

sections = ['When to use it', 'What you get', 'What happens', 'What changes and when it asks',
            'If it goes wrong', 'Related workflows and skills']
for page, skill in sorted(expected.items()):
    parts = re.split(r'^## (.+)\n', prose(page), flags=re.M)
    wanted = sections.copy()
    if skill not in {'starcrew-cycle', 'starcrew-scout'}:
        wanted.insert(2, 'Try it')
    require(parts[1::2] == wanted and all(body.strip() for body in parts[2::2]),
            f'{page.name}: expected nonempty guide sections {wanted}')
    require(f'`{skill}`' in parts[2], f'{page.name}: missing matching public skill name {skill}')

require(links(README).count(PUBLIC + 'docs/skills/README.md') == 1,
        'README must link once to the published index (the index is not in npm)')


def check_page(page, source=None):
    destinations = []
    for href in links(page, source):
        url = urlsplit(href)
        if href.startswith(PUBLIC):
            target = ROOT / unquote(url.path.removeprefix(urlsplit(PUBLIC).path))
        elif url.scheme or url.netloc:
            continue  # External resources are not fetched in this test.
        else:
            target = page.parent / unquote(url.path) if url.path else page
            require(page != README or not url.path,
                    f'README needs a public URL for {href}; it also ships without docs')
        target = target.resolve()
        require(ROOT in target.parents and target.is_file(),
                f'{page.relative_to(ROOT)}: missing repository destination {href}')
        require(not url.fragment or unquote(url.fragment) in anchors(target),
                f'{page.relative_to(ROOT)}: missing anchor in {href}')
        destinations.append(target)
    if page == INDEX:
        indexed = Counter(p.name for p in destinations if p.parent == GUIDES and p != INDEX)
        require(indexed == Counter(p.name for p in expected),
                f'index must link to every roster guide exactly once; got {dict(indexed)}')
    return len(destinations)


pages = [README, INDEX, *sorted(actual), *sorted((ROOT / 'docs/workflows').glob('*.md'))]
checked = sum(check_page(page) for page in pages)

# Mutate disposable in-memory copies, never the checkout. Exercise the same URL,
# anchor and visible-index checks, and require the particular failure we expect.
sample, *others = sorted(expected)
label, href = expected[sample], sample.name
rest = '\n'.join(f'[{expected[p]}]({p.name})' for p in others)
for replacement, failure in [
    (f'<!--\n[{label}]({href})\n-->', 'index must link'),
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
    try:
        check_page(INDEX, variant)
    except SystemExit as error:
        require(failure and failure in str(error), f'unexpected mutation failure: {error}')
    else:
        require(not failure, f'index mutation escaped detection: {replacement}')

print(f'PASS: {len(expected)} roster guides indexed exactly once; {checked} repository links checked')
