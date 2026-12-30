#!/usr/bin/env python3
"""Fail the build if a secret-shaped string or a real-looking email is committed.

Offline and dependency-free: plain patterns over the working tree, no network,
no service, no account. Run it locally with:

    python3 .github/scripts/check_no_secrets.py
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

SKIP_DIRS = {".git", "build", ".dart_tool", ".idea", "assets", "node_modules"}
SKIP_SUFFIXES = {
    ".png", ".jpg", ".jpeg", ".gif", ".webp", ".ico", ".bmp", ".svg",
    ".ttf", ".otf", ".woff", ".woff2", ".zip", ".apk", ".jar", ".so",
    ".a", ".dylib", ".dll", ".exe", ".pdf", ".lock", ".keystore", ".jks",
}

PATTERNS = [
    ("GitHub token", re.compile(r"\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}")),
    ("GitHub fine-grained token", re.compile(r"\bgithub_pat_[A-Za-z0-9_]{20,}")),
    ("AWS access key", re.compile(r"\bAKIA[0-9A-Z]{16}\b")),
    ("Google API key", re.compile(r"\bAIza[0-9A-Za-z_\-]{30,}")),
    ("Slack token", re.compile(r"\bxox[baprs]-[A-Za-z0-9\-]{10,}")),
    ("Stripe key", re.compile(r"\b(?:sk|rk)_(?:live|test)_[A-Za-z0-9]{16,}")),
    ("OpenAI-style key", re.compile(r"\bsk-[A-Za-z0-9]{20,}")),
    ("private key block", re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----")),
    ("JSON web token", re.compile(
        r"\beyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}")),
    ("long hex secret", re.compile(r"\b[0-9a-fA-F]{64,}\b")),
]

EMAIL = re.compile(r"\b[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,24}\b")
# Only real-looking top level domains count, so asset names such as
# "icon-app-20x20@2x.png" are not mistaken for addresses.
EMAIL_TLDS = {
    "com", "org", "net", "edu", "gov", "mil", "int", "io", "co", "dev",
    "app", "ai", "me", "info", "biz", "xyz", "tech", "cloud", "site",
    "online", "store", "shop", "pro", "name", "email", "live", "page",
    "uk", "de", "fr", "es", "it", "nl", "se", "no", "dk", "fi", "pl",
    "ru", "tr", "eg", "sa", "ae", "qa", "kw", "jo", "ma", "tn", "dz",
    "us", "ca", "mx", "br", "ar", "au", "nz", "in", "pk", "bd", "id",
    "my", "sg", "ph", "th", "vn", "jp", "kr", "cn", "hk", "za", "ng",
    "ke", "gh", "ie", "pt", "ch", "at", "be", "cz", "gr", "il",
}
# Addresses that are plainly placeholders, not anybody's inbox.
EMAIL_ALLOWED_DOMAINS = (
    "example.com",
    "example.org",
    "example.net",
    "users.noreply.github.com",
)


def text_files():
    for path in sorted(ROOT.rglob("*")):
        if not path.is_file():
            continue
        if any(part in SKIP_DIRS for part in path.parts):
            continue
        if path.suffix.lower() in SKIP_SUFFIXES:
            continue
        yield path


def main():
    problems = []
    scanned = 0
    for path in text_files():
        try:
            text = path.read_text(encoding="utf-8")
        except (UnicodeDecodeError, OSError):
            continue
        scanned += 1
        relative = path.relative_to(ROOT)
        for number, line in enumerate(text.splitlines(), start=1):
            for label, pattern in PATTERNS:
                if pattern.search(line):
                    problems.append(
                        "%s:%d: possible %s" % (relative, number, label)
                    )
            for match in EMAIL.finditer(line):
                address = match.group(0).lower()
                domain = address.rsplit("@", 1)[-1]
                tld = domain.rsplit(".", 1)[-1]
                if tld not in EMAIL_TLDS:
                    continue
                if domain not in EMAIL_ALLOWED_DOMAINS:
                    problems.append(
                        "%s:%d: email address %s (personal data)"
                        % (relative, number, address)
                    )

    if problems:
        print("Refusing to continue: %d finding(s)." % len(problems))
        for problem in problems:
            print("  " + problem)
        print(
            "\nRemove the value, or add the file to SKIP_DIRS / the domain to\n"
            "EMAIL_ALLOWED_DOMAINS if it is a documented placeholder."
        )
        return 1

    print("Secret scan clean: %d text files, no secret-shaped strings, no personal email." % scanned)
    return 0


if __name__ == "__main__":
    sys.exit(main())
