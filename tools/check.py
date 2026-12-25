# /// script
# requires-python = ">=3.12"
# ///
# Copyright (c) 2026 James Maes (KofTwentyTwo)
# SPDX-License-Identifier: MIT
"""Checks a repository against the parts of the core standard that a script can judge.

By default it looks at the comments and headers on lines changed since main, so that an old
repository can adopt the standards without being cleaned up all at once.
"""

import argparse
import re
import subprocess
import sys
from collections.abc import Iterator
from dataclasses import dataclass
from pathlib import Path, PurePosixPath

MAX_AGENTS_LINES = 40
LEVELS = ("Everything", "Runs for people", "Installed by others")
SOURCE_SUFFIXES = frozenset(
   (".java", ".kt", ".swift", ".cs", ".ts", ".tsx", ".py", ".go", ".rs", ".c", ".cc", ".cpp", ".h", ".hpp", ".sh", ".ps1", ".hlsl", ".metal"),
)
COMMENT = re.compile(r"^\s*(?://|/\*|\*|#(?!!)|--|<!--)|\s(?://|#)\s")
HEADER_LINES = 12

################################################################################
# these describe how a change was made rather than how the code works. they    #
# are kept narrow, because a false alarm teaches people to ignore real ones.   #
################################################################################
PROCESS_WORDS = re.compile(
   r"\bK22-[A-Z]+|\bEX-\d{4}\b"
   r"|\b(?:phase|milestone|gate|sprint|workstream) \d"
   r"|\bthis (?:commit|PR|pull request|change ?set)\b"
   r"|\b(?:as requested|per (?:the )?review|review feedback|reviewer asked)\b"
   r"|\b(?:generated|written|added|authored|suggested) by (?:an? )?(?:AI|agent|Claude|Codex|ChatGPT|Gemini|Copilot)\b",
   re.IGNORECASE,
)

LOCK_FILES = {
   "package.json": ("package-lock.json", "pnpm-lock.yaml", "yarn.lock", "bun.lock"),
   "pyproject.toml": ("uv.lock",),
   "Cargo.toml": ("Cargo.lock",),
   "Package.swift": ("Package.resolved",),
}

FORBIDDEN_NAMES = re.compile(r"(^|/)(\.env(\.local|\.production)?|id_(rsa|ed25519)|.*\.(tfstate|tfstate\.backup|p12|pfx|jks))$")


@dataclass(frozen=True)
class Finding:
   """One thing to fix, with the name used to allow it in AGENTS.md."""

   name: str
   message: str


@dataclass(frozen=True)
class Line:
   """One line of a source file."""

   path: str
   number: int
   text: str


class Repository:
   """Reads a Git checkout. Only tracked files count, so build output is never checked."""

   def __init__(self, root: Path, base: str) -> None:
      """Remember where the checkout is and what to compare it with."""
      self.root = root
      self.base = base
      self.files = self._git("ls-files", "-z").rstrip("\0").split("\0")

   def _git(self, *arguments: str) -> str:
      """Run Git here and return what it printed."""
      command = ["git", "-C", str(self.root), *arguments]
      result = subprocess.run(command, capture_output=True, check=True)  # noqa: S603
      return result.stdout.decode("utf-8", errors="replace")

   def text(self, path: str) -> str:
      """Return a file's text, or nothing when the repository doesn't have it."""
      file = self.root / path
      return file.read_text(encoding="utf-8", errors="replace") if file.is_file() else ""

   def source_files(self) -> list[str]:
      """List the hand-written source files."""
      return [path for path in self.files if PurePosixPath(path).suffix in SOURCE_SUFFIXES and "generated" not in path.lower()]

   def all_lines(self) -> Iterator[Line]:
      """Walk every line of every source file."""
      for path in self.source_files():
         for number, text in enumerate(self.text(path).splitlines(), 1):
            yield Line(path, number, text)

   def added_files(self) -> set[str]:
      """List the files that are new since the base branch."""
      return set(self._git("diff", "--name-only", "--diff-filter=A", "-z", f"{self.base}...HEAD").split("\0"))

   def added_lines(self) -> Iterator[Line]:
      """Walk the source lines that are new since the base branch."""
      sources = set(self.source_files())
      path, number = "", 0
      for row in self._git("diff", "--unified=0", "--no-color", "--no-ext-diff", f"{self.base}...HEAD").splitlines():
         if row.startswith("+++ "):
            path = row.removeprefix("+++ b/")
         elif match := re.match(r"@@ -\S+ \+(\d+)", row):
            number = int(match.group(1))
         elif row.startswith("+"):
            if path in sources:
               yield Line(path, number, row[1:])
            number += 1


def check_files(repository: Repository) -> Iterator[Finding]:
   """Look for the files every repository has, and for ones none should have."""
   for name in ("README.md", "AGENTS.md", "CLAUDE.md", ".gitignore", ".gitattributes", ".editorconfig"):
      if name not in repository.files:
         yield Finding("files", f"{name} is missing")

   if "CLAUDE.md" in repository.files and repository.text("CLAUDE.md").strip() != "@AGENTS.md":
      yield Finding("files", "CLAUDE.md should contain only @AGENTS.md")

   if "Level: Installed by others" in repository.text("AGENTS.md"):
      for name in ("LICENSE", "SECURITY.md"):
         if name not in repository.files:
            yield Finding("files", f"{name} is missing, and others install this")

   for path in repository.files:
      if FORBIDDEN_NAMES.search(path):
         yield Finding("private-files", f"{path} looks like a secret or saved state")


def check_agents_file(repository: Repository) -> Iterator[Finding]:
   """Make sure AGENTS.md is short, because it is loaded into every session."""
   text = repository.text("AGENTS.md")
   if not text:
      return

   length = len(text.splitlines())
   if length > MAX_AGENTS_LINES:
      yield Finding("agents-file", f"AGENTS.md has {length} lines; the limit is {MAX_AGENTS_LINES}")

   if not any(f"Level: {level}" in text for level in LEVELS):
      yield Finding("agents-file", f"AGENTS.md needs a line starting 'Level:' with one of: {', '.join(LEVELS)}")


def check_lock_files(repository: Repository) -> Iterator[Finding]:
   """Look for a lock file beside each manifest or, for a workspace, in any folder above it."""
   files = set(repository.files)
   for path in map(PurePosixPath, repository.files):
      names = LOCK_FILES.get(path.name)
      if names and not any(str(folder / name) in files for folder in path.parents for name in names):
         yield Finding("lock-files", f"{path} has no lock file ({' or '.join(names)})")


def check_source(repository: Repository, *, everything: bool) -> Iterator[Finding]:
   """Look for missing license headers and for comments about process."""
   sources = repository.source_files()
   for path in sources if everything else sorted(set(sources) & repository.added_files()):
      if "copyright" not in "\n".join(repository.text(path).splitlines()[:HEADER_LINES]).lower():
         yield Finding("license-header", f"{path} has no license header")

   for line in repository.all_lines() if everything else repository.added_lines():
      match = PROCESS_WORDS.search(line.text) if COMMENT.search(line.text) else None
      if match:
         yield Finding("process-comment", f"{line.path}:{line.number} mentions '{match.group()}'")


def allowed_names(repository: Repository) -> set[str]:
   """Read which checks this repository has chosen to differ from."""
   _, _, differences = repository.text("AGENTS.md").partition("## Differences")
   section, _, _ = differences.partition("\n## ")
   return set(re.findall(r"^- `([\w-]+)`:", section, re.MULTILINE))


def check(repository: Repository, *, everything: bool = False) -> list[Finding]:
   """Run every check and return what this repository has not chosen to allow."""
   findings = [
      *check_files(repository),
      *check_agents_file(repository),
      *check_lock_files(repository),
      *check_source(repository, everything=everything),
   ]
   allowed = allowed_names(repository)
   return [finding for finding in findings if finding.name not in allowed]


def main() -> int:
   """Print the findings, and fail when there are any."""
   parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
   parser.add_argument("path", nargs="?", type=Path, default=Path())
   parser.add_argument("--base", default="origin/main", help="branch to compare with (default: origin/main)")
   parser.add_argument("--all", action="store_true", dest="everything", help="check every source line, not only new ones")
   arguments = parser.parse_args()

   findings = check(Repository(arguments.path, arguments.base), everything=arguments.everything)
   for finding in findings:
      sys.stdout.write(f"{finding.name}: {finding.message}\n")

   sys.stdout.write(f"{len(findings)} to fix\n" if findings else "All good\n")
   return 1 if findings else 0


if __name__ == "__main__":
   sys.exit(main())
