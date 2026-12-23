"""Check common local Markdown links without network requests or dependencies."""
import argparse
import html
import posixpath
import re
import subprocess
import unicodedata
from pathlib import Path
from urllib.parse import unquote, urlsplit

INLINE = re.compile(r'!?\[[^\]\n]*\]\(\s*(<[^>\n]+>|(?:[^()\s]|\([^()\n]*\))+)(?:\s+["\x27][^\n]*?["\x27])?\s*\)')
REFERENCE = re.compile(r'^\s{0,3}\[[^\]\n]+\]:\s*(<[^>\n]+>|\S+)', re.M)
HTML_LINK = re.compile(r'\b(?:href|src)\s*=\s*["\x27]([^"\x27]+)["\x27]', re.I)
EXPLICIT_ID = re.compile(r'<[a-z][^>]*?\s(?:id|name)\s*=\s*["\x27]([^"\x27]+)["\x27]', re.I)
FENCE = re.compile(r'^\s{0,3}(\x60{3,}|~{3,})')
CODE = re.compile(r'(\x60+).*?\1')
HEADING = re.compile(r'^\s{0,3}#{1,6}\s+(.+?)\s*#*\s*$')
ACTIVE = {'README.md', 'docs/README.md', 'rydeme-partner/README.md', 'rydeme-partner/ROADMAP.md'}


def visible(text):
    """Yield visible lines, preserving line numbers for diagnostics."""
    fence = None
    comment = False
    for number, line in enumerate(text.splitlines(), 1):
        if fence is None:
            if comment:
                _, end, line = line.partition('-->')
                if not end:
                    continue
                comment = False
            line = re.sub(r'<!--.*?-->', '', line)
            line, start, _ = line.partition('<!--')
            comment = bool(start)
        m = FENCE.match(line)
        if m:
            mark = m.group(1)
            if fence is None:
                fence = mark
            elif mark.startswith(fence) and not line[m.end():].strip():
                fence = None
            continue
        if fence is None:
            yield number, line


def slug(text):
    text = re.sub(r'!?\[([^\]]+)\]\([^)]*\)', r'\1', text)
    text = html.unescape(re.sub(r'<[^>]+>', '', text)).lower()
    return ''.join(
        '-' if c.isspace() else c for c in text
        if c in '_-' or c.isspace() or unicodedata.category(c)[0] in 'LMN'
    )


def headings(text):
    result = set()
    counts = {}
    previous = ''
    for _, line in visible(text):
        result.update(EXPLICIT_ID.findall(CODE.sub('', line)))
        m = HEADING.match(line)
        title = m.group(1) if m else None
        if title is None and previous.strip() and re.fullmatch(r'\s{0,3}(=+|-+)\s*', line):
            title = previous.strip()
        if title:
            key = slug(title)
            n = counts.get(key, 0)
            candidate = key if not n else f'{key}-{n}'
            while candidate in result:
                n += 1
                candidate = f'{key}-{n}'
            counts[key] = n + 1
            result.add(candidate)
        previous = line
    return result


def inventory(root):
    """Keep Git's exact path spelling even on case-insensitive filesystems."""
    try:
        listing = subprocess.check_output(
            ['git', '-C', str(root), 'ls-files', '-z'], stderr=subprocess.DEVNULL
        ).decode('utf-8').split('\0')
        return {p for p in listing if p}
    except (OSError, subprocess.CalledProcessError):
        return {p.relative_to(root).as_posix() for p in root.rglob('*') if p.is_file()
                and not {'.git', 'node_modules'}.intersection(p.relative_to(root).parts)}


def check(root):
    paths = inventory(root)
    files = sorted(root / p for p in paths if p.lower().endswith('.md'))
    directories = {parent.as_posix() for p in paths for parent in Path(p).parents}
    errors, external, branch_review = [], set(), set()
    cache = {}
    checked = 0
    if not files:
        errors.append(f'No Markdown files found in {root}')
    for source in files:
        rel = source.relative_to(root).as_posix()
        try:
            content = source.read_text(encoding='utf-8-sig')
        except (OSError, UnicodeError) as exc:
            errors.append(f'{source.relative_to(root)}: {exc}')
            continue
        for number, line in visible(content):
            line = CODE.sub('', line)
            links = INLINE.findall(line) + REFERENCE.findall(line) + HTML_LINK.findall(line)
            for target in links:
                target = html.unescape(target.strip('<>'))
                try:
                    uri = urlsplit(target)
                except ValueError:
                    errors.append(f'{source.relative_to(root)}:{number}: invalid URL {target}')
                    continue
                if uri.scheme or uri.netloc:
                    external.add(target)
                    # Active instructions should use stable local links, release links or
                    # immutable commit URLs. Branch URLs need human review after ref changes.
                    if rel.startswith('docs/ai/') or rel in ACTIVE:
                        match = re.match(
                            r'(?:github\.com/diskondire/RydeME-Partner/(?:tree|blob|raw)|'
                            r'raw\.githubusercontent\.com/diskondire/RydeME-Partner)/([^/]+)',
                            uri.netloc + uri.path, re.I)
                        if match and not re.fullmatch(r'[0-9a-f]{7,40}|v[0-9][^/]*', match.group(1), re.I):
                            branch_review.add(f'{rel}:{number}: {target}')
                    continue
                checked += 1
                location = f'{source.relative_to(root)}:{number}: {target}'
                path = rel
                if uri.path:
                    path = posixpath.normpath(posixpath.join(posixpath.dirname(rel), unquote(uri.path)))
                if path in directories and uri.fragment:
                    path = posixpath.normpath(posixpath.join(path, 'README.md'))
                if path not in paths and path not in directories:
                    errors.append(location + ' — missing, untracked, wrong case or outside repository')
                    continue
                destination = (root / path).resolve()
                if not destination.is_relative_to(root) or not destination.exists():
                    errors.append(location + ' — missing or outside checkout')
                    continue
                if uri.fragment and destination.suffix.lower() == '.md':
                    if destination not in cache:
                        try:
                            cache[destination] = headings(destination.read_text(encoding='utf-8-sig'))
                        except (OSError, UnicodeError):
                            cache[destination] = set()
                    if unquote(uri.fragment) not in cache[destination]:
                        errors.append(location + ' — missing heading anchor')
    return len(files), checked, len(external), errors, sorted(branch_review)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root', type=Path, default=Path(__file__).resolve().parent.parent)
    args = parser.parse_args()
    files, links, external, errors, branch_review = check(args.root.resolve())
    for error in errors:
        print(error)
    for warning in branch_review:
        print('REVIEW branch URL (not verified): ' + warning)
    print(f'{files} Markdown files; {links} local targets; {external} external URLs unchecked; '
          f'branch URLs for review: {len(branch_review)}; errors: {len(errors)}.')
    return bool(errors)


if __name__ == '__main__':
    raise SystemExit(main())
