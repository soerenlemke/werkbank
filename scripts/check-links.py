#!/usr/bin/env python3
"""Check that relative links in Markdown files point to files that exist.

Usage: python3 scripts/check-links.py [root]

Checks inline links and images — [text](target) — in every *.md file under root
(default: the repository root), skipping fenced code blocks and inline code.
External links (http, https, mailto) and pure anchors (#section) are ignored;
anchors on relative links are stripped before the check. Links that leave the
repository (for example ../blob/main/... in GitHub-rendered text) are reported too.
Exits 1 if any link is broken.
"""
import pathlib
import re
import sys

LINK = re.compile(r"!?\[[^\]]*\]\(\s*<?([^)\s>]+)>?(?:\s+\"[^\"]*\")?\s*\)")
INLINE_CODE = re.compile(r"`[^`]*`")
SKIP_DIRS = {".git", "node_modules"}


def links(path):
    in_fence = False
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        if line.lstrip().startswith(("```", "~~~")):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        for match in LINK.finditer(INLINE_CODE.sub("", line)):
            yield number, match.group(1)


def broken_links(root):
    for path in sorted(root.rglob("*.md")):
        if SKIP_DIRS & set(path.relative_to(root).parts):
            continue
        for number, target in links(path):
            if re.match(r"^[a-z][a-z0-9+.-]*:", target, re.I) or target.startswith("#"):
                continue
            file_part = target.split("#", 1)[0]
            resolved = (path.parent / file_part).resolve()
            if root not in resolved.parents and resolved != root:
                yield path.relative_to(root), number, target, "points outside the repository"
            elif not resolved.exists():
                yield path.relative_to(root), number, target, "does not exist"


def main():
    root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".").resolve()
    problems = list(broken_links(root))
    for path, number, target, reason in problems:
        print(f"{path}:{number}: broken link '{target}' ({reason})")
    print(f"{len(problems)} broken link(s)" if problems else "All relative links OK")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
