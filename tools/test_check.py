################################################
# Copyright (c) 2026 James Maes (KofTwentyTwo) #
# SPDX-License-Identifier: MIT                 #
################################################

#################################################################
# Tests for check.py, run against small throwaway repositories. #
#################################################################

import dataclasses
import subprocess
import tempfile
import unittest
from pathlib import Path

from check import Repository, check
from company import Company, load

GOOD_FILES = {
   "README.md": "# Sample\n\n## Quick start\n\n## Develop\n\n## Layout\n\n## Help\n",
   "CHANGELOG.md": "# Changelog\n\n## Unreleased\n\n## 1.0.0 - 2026-12-25\n",
   ".gitea/workflows/build.yaml": "uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/go.yaml@v1\n",
   "AGENTS.md": "# Sample\n\nLevel: Everything\n",
   "CLAUDE.md": "@AGENTS.md\n",
   ".gitignore": "build/\n",
   ".gitattributes": "* text=auto eol=lf\n",
   ".editorconfig": "root = true\n",
}

HEADER = "/*\n * Copyright (c) 2026 James Maes (KofTwentyTwo)\n */\n"

TRAILING = "per review"


#######################################
# Draws a flower box around one line. #
#######################################
def boxed(text: str) -> str:
   edge = "/" * (len(text) + 6)
   return f"{edge}\n// {text} //\n{edge}\n"


################################################################################
# Each test starts from a repository with nothing to fix and breaks one thing. #
################################################################################
class CheckTest(unittest.TestCase):
   #########################################################
   # Commit the good files on main, then move to a branch. #
   #########################################################
   def setUp(self) -> None:  # pyright: ignore[reportImplicitOverride]
      folder = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
      self.addCleanup(folder.cleanup)
      self.root = Path(folder.name)
      self.git("init", "--quiet", "--initial-branch=main")
      self.commit(GOOD_FILES)
      self.git("switch", "--quiet", "--create", "work")

   ####################################################################################
   # Run Git in the test repository, ignoring the settings of whoever runs the tests. #
   ####################################################################################
   def git(self, *arguments: str) -> None:
      settings = ["-c", "user.name=Test", "-c", "user.email=test@example.com", "-c", "commit.gpgsign=false", "-c", "core.autocrlf=false"]
      subprocess.run(["git", "-C", str(self.root), *settings, *arguments], check=True, capture_output=True)

   #####################################
   # Write some files and commit them. #
   #####################################
   def commit(self, files: dict[str, str], title: str = "test: sample") -> None:
      for name, text in files.items():
         path = self.root / name
         path.parent.mkdir(parents=True, exist_ok=True)
         path.write_text(text, encoding="utf-8", newline="\n")
      self.git("add", "--all")
      self.git("commit", "--quiet", "--message", title)

   ####################################
   # Return the name of each finding. #
   ####################################
   def names(self, *, everything: bool = False, company: Company | None = None) -> list[str]:
      return [finding.name for finding in check(Repository(self.root, "main"), company or load(), everything=everything)]

   #########################################################################
   # The starting point has to be clean, or the other tests prove nothing. #
   #########################################################################
   def test_good_repository_has_no_findings(self) -> None:
      self.commit({"src/Good.java": HEADER + boxed("a held order never ships") + "class Good {}\n"})
      self.assertEqual(self.names(everything=True), [])

   ##############################################
   # A repository without a README is reported. #
   ##############################################
   def test_missing_file(self) -> None:
      self.git("rm", "--quiet", "README.md")
      self.assertEqual(self.names(), ["files"])

   #######################################
   # CLAUDE.md only points at AGENTS.md. #
   #######################################
   def test_claude_file_with_its_own_rules(self) -> None:
      self.commit({"CLAUDE.md": "# Other rules\n"})
      self.assertEqual(self.names(), ["files"])

   ##########################
   # AGENTS.md has a limit. #
   ##########################
   def test_long_agents_file(self) -> None:
      self.commit({"AGENTS.md": "Level: Everything\n" + "line\n" * 40})
      self.assertEqual(self.names(), ["agents-file"])

   ##############################################################
   # Published software also has a license and a security page. #
   ##############################################################
   def test_installed_by_others_needs_more_files(self) -> None:
      self.commit({"AGENTS.md": "Level: Installed by others\n"})
      self.assertEqual(self.names(), ["files", "files"])

   ####################################################
   # Saved infrastructure state never belongs in Git. #
   ####################################################
   def test_private_file(self) -> None:
      self.commit({"live/terraform.tfstate": "{}\n"})
      self.assertEqual(self.names(), ["private-files"])

   ################################################
   # A workspace keeps one lock file at its root. #
   ################################################
   def test_lock_file_can_be_above_the_manifest(self) -> None:
      self.commit({"apps/web/package.json": "{}\n", "apps/web/README.md": "# Web\n", "README.md": GOOD_FILES["README.md"] + "\nweb\n"})
      self.assertEqual(self.names(), ["lock-files"])
      self.commit({"pnpm-lock.yaml": "\n"})
      self.assertEqual(self.names(), [])

   ###################################
   # New source files need a header. #
   ###################################
   def test_missing_license_header(self) -> None:
      self.commit({"src/Bad.java": "class Bad {}\n"})
      self.assertEqual(self.names(), ["license-header"])

   ####################################################################
   # Comments about how the change was made are reported, one by one. #
   ####################################################################
   def test_process_comments(self) -> None:
      comments = [
         "phase 3 of the migration",
         "K22-CODE-09",
         "EX-0005 allows it",
         "added in this PR",
         "as requested",
         "Generated by Claude",
      ]
      self.commit({"src/Bad.java": HEADER + "".join(map(boxed, comments)) + f"int total = 0; // {TRAILING}\n"})
      self.assertEqual(self.names(), ["process-comment"] * (len(comments) + 1))

   ################################################################################
   # Words that only look like process are fine in code and in real explanations. #
   ################################################################################
   def test_ordinary_comments_and_code_are_left_alone(self) -> None:
      lines = [
         "the motor has three phases",
         "this change of state is final",
         "ask Claude for a summary, then trim it",
      ]
      self.commit({"src/Good.java": HEADER + "".join(map(boxed, lines)) + 'String label = "phase 1";\n'})
      self.assertEqual(self.names(), [])

   #######################################################
   # Every comment is boxed, and the box has to be even. #
   #######################################################
   def test_loose_comments(self) -> None:
      loose = ["// one line", "/// documentation", "//////////\n// uneven //\n//////////"]
      for number, text in enumerate(loose):
         self.commit({f"src/Loose{number}.swift": HEADER + text + "\n"})
      self.assertEqual(self.names(), ["loose-comment"] * len(loose))

   ################################################################
   # A linter or an editor reads these, so they stay as they are. #
   ################################################################
   def test_comments_for_tools(self) -> None:
      python = "###############\n# Copyright 1 #\n###############\n"
      self.commit({"go/main.go": HEADER + "//go:build linux\n", "tool.py": "#!/usr/bin/env python3\n" + python + "import os  # noqa: F401\n"})
      self.assertEqual(self.names(everything=True), [])

   #############################################################################
   # People find their way around faster when every README has the same parts. #
   #############################################################################
   def test_readme_parts(self) -> None:
      self.commit({"README.md": "# Sample\n\n## Develop\n"})
      self.assertEqual(self.names(), ["readme"])
      self.commit({"README.md": "# Sample\n\n## Develop\n\n## Quick start\n\n## Layout\n\n## Help\n"})
      self.assertEqual(self.names(), ["readme"])

   def test_sub_project_needs_a_readme_and_a_mention(self) -> None:
      self.commit({"agent/go.mod": "module agent\n", "tests/fixtures/go.mod": "module fixture\n"})
      self.assertEqual(self.names(), ["readme", "readme"])
      self.commit({"agent/README.md": "# Agent\n", "README.md": GOOD_FILES["README.md"] + "\nagent\n"})
      self.assertEqual(self.names(), [])

   #################################################################
   # Declaring the app works before the first project file exists. #
   #################################################################
   def test_declared_app_needs_instructions_guide_and_link(self) -> None:
      agents = GOOD_FILES["AGENTS.md"] + "App: cross-platform  \n"
      self.commit({"AGENTS.md": agents})
      self.assertEqual(self.names(), ["platforms"] * 3)
      self.commit({"AGENTS.md": agents + "Read practice/cross-platform-apps.md\n", "README.md": GOOD_FILES["README.md"] + "[Platforms](docs/platforms.md)\n"})
      self.assertEqual(self.names(), ["platforms"])
      self.commit({"docs/platforms.md": "  \n"})
      self.assertEqual(self.names(), ["platforms"])
      self.commit({"docs/platforms.md": "# Reader\n\n{{Fill this in}}\n"})
      self.assertEqual(self.names(), ["platforms"])
      self.commit({"docs/platforms.md": "# Reader\n\nWindows and Mac both open files.\n"})
      self.assertEqual(self.names(everything=True), [])

   ################################################################
   # Check the two supported layouts when the first port appears. #
   ################################################################
   def test_new_port_prompts_even_without_declaration(self) -> None:
      self.commit({"windows/src/Viewer.csproj": "", "windows/src/README.md": "Viewer", "README.md": GOOD_FILES["README.md"] + "Viewer\n"})
      self.assertEqual(self.names(), [])
      self.commit({"linux/CMakeLists.txt": ""})
      self.assertIn("platforms", self.names())
      self.git("rm", "-r", "--quiet", "linux", "windows")
      self.commit({"app/macos/Viewer.xcodeproj/project.pbxproj": "", "app/ios/Viewer.xcodeproj/project.pbxproj": ""})
      self.assertIn("platforms", self.names())

   ##################################################################
   # Templates, shared code and a single target do not make a port. #
   ##################################################################
   def test_other_projects_keep_their_existing_checks(self) -> None:
      self.commit({"templates/repo/AGENTS.md": "App: cross-platform\n", "apple/CMakeLists.txt": "", "ios/App.xcodeproj/project.pbxproj": "", "linux/README.md": "notes"})
      self.assertEqual(self.names(), [])

   ###########################################################
   # Existing products adopt the guide with their next port. #
   ###########################################################
   def test_existing_layout_waits_for_next_platform(self) -> None:
      self.git("switch", "--quiet", "main")
      self.commit({"macos/App.xcodeproj/project.pbxproj": "", "ios/App.xcodeproj/project.pbxproj": ""})
      self.git("switch", "--quiet", "--create", "port")
      self.assertEqual(self.names(everything=True), [])
      self.commit({"linux/CMakeLists.txt": ""})
      self.assertIn("platforms", self.names())

   #############################################################
   # Start a real project with the files a contributor copies. #
   #############################################################
   def test_starter_instructions_lead_to_a_checked_guide(self) -> None:
      templates = Path(__file__).resolve().parents[1] / "templates"
      agents = (templates / "repo/AGENTS.md").read_text(encoding="utf-8")
      agents = agents.replace("{{Everything, Runs for people, or Installed by others}}", "Everything")
      prompt = next(line for line in agents.splitlines() if "App: cross-platform" in line)
      agents = agents.replace(prompt, "App: cross-platform")
      self.assertIn("practice/cross-platform-apps.md", agents)
      self.commit({"AGENTS.md": agents, "docs/platforms.md": (templates / "platforms.md").read_text(encoding="utf-8")})
      self.assertEqual(self.names(), ["platforms", "platforms"])
      self.commit({"README.md": GOOD_FILES["README.md"] + "[Tasks](./docs/platforms.md)\n", "docs/platforms.md": "# Tasks\n\nOpen a document.\n"})
      self.assertEqual(self.names(), [])
      self.git("rm", "--cached", "--quiet", "docs/platforms.md")
      self.assertEqual(self.names(), ["platforms"])

   ####################################################################
   # A new platform can use a Swift package without an Xcode project. #
   ####################################################################
   def test_swift_package_and_named_difference(self) -> None:
      self.commit({"linux/CMakeLists.txt": "", "macos/Package.swift": HEADER, "macos/Package.resolved": "", "macos/README.md": "Mac", "README.md": GOOD_FILES["README.md"] + "Mac\n"})
      self.assertIn("platforms", self.names())
      self.commit({"AGENTS.md": GOOD_FILES["AGENTS.md"] + "\n## Differences\n\n- `platforms`: builds library samples only.\n"})
      self.assertEqual(self.names(), [])

   ###################################################################################
   # A project with two existing targets needs a declaration when it adopts a guide. #
   ###################################################################################
   def test_guide_introduced_on_branch(self) -> None:
      self.git("switch", "--quiet", "main")
      self.commit({"macos/App.xcodeproj/project.pbxproj": "", "linux/CMakeLists.txt": ""})
      self.git("switch", "--quiet", "--create", "guide")
      self.commit({"docs/platforms.md": "# Open a file\n", "README.md": GOOD_FILES["README.md"] + "[Platforms](docs/platforms.md)\n"})
      self.assertIn("platforms", self.names())

   ######################################################################
   # Dropping the guide and declaration together must still be visible. #
   ######################################################################
   def test_guide_removed_from_base(self) -> None:
      self.git("switch", "--quiet", "main")
      self.commit(
         {
            "macos/App.xcodeproj/project.pbxproj": "",
            "linux/CMakeLists.txt": "",
            "AGENTS.md": GOOD_FILES["AGENTS.md"] + "App: cross-platform\nRead practice/cross-platform-apps.md\n",
            "docs/platforms.md": "# Open a file\n",
            "README.md": GOOD_FILES["README.md"] + "[Platforms](docs/platforms.md)\n",
         }
      )
      self.git("switch", "--quiet", "--create", "remove")
      self.git("rm", "--quiet", "docs/platforms.md")
      self.commit({"AGENTS.md": GOOD_FILES["AGENTS.md"], "README.md": GOOD_FILES["README.md"]})
      self.assertIn("platforms", self.names())

   def test_changelog_line_for_a_noticeable_change(self) -> None:
      self.commit({"notes.txt": "1\n"}, "refactor: tidy")
      self.assertEqual(self.names(), [])
      self.commit({"notes.txt": "2\n"}, "fix(labels): print on the first try")
      self.assertEqual(self.names(), ["changelog"])
      self.commit({"CHANGELOG.md": "# Changelog\n\n## Unreleased\n\n- Labels print on the first try.\n"})
      self.assertEqual(self.names(), [])

   def test_changelog_heading(self) -> None:
      self.commit({"CHANGELOG.md": "# Changelog\n\n## Next\n"})
      self.assertEqual(self.names(), ["changelog"])

   def test_pipeline_is_required_and_shared(self) -> None:
      self.commit({".gitea/workflows/extra.yaml": "jobs:\n  own:\n    steps:\n      - run: make\n", ".circleci/config.yml": "version: 2\n"})
      self.assertEqual(self.names(), ["pipeline", "pipeline"])
      self.git("rm", "-r", "--quiet", ".gitea", ".circleci")
      self.assertEqual(self.names(), ["pipeline"])

   ##############################################################################
   # Another company can use another forge, other files and another README, and #
   # let the forge run every pipeline by itself.                                #
   ##############################################################################
   def test_company_decides_what_differs(self) -> None:
      company = load()
      company = dataclasses.replace(
         company,
         repository=dataclasses.replace(company.repository, files=["CODEOWNERS"], readme=["Install"]),
         pipeline=dataclasses.replace(company.pipeline, folders=[".circleci"], required=False, retired=[]),
         comments=dataclasses.replace(company.comments, never=[r"\bSHOP-\d+"]),
      )
      self.git("rm", "-r", "--quiet", ".gitea")
      self.commit({"src/Bad.java": HEADER + boxed("SHOP-12 asked for this")})
      self.assertEqual(self.names(company=company), ["files", "readme", "process-comment"])
      self.commit({"CODEOWNERS": "* @team\n", "README.md": "# Sample\n\n## Install\n", "src/Bad.java": HEADER, ".circleci/config.yml": "setup: true\n"})
      self.assertEqual(self.names(company=company), [])

   ####################################################################
   # An old repository isn't asked to clean up everything on day one. #
   ####################################################################
   def test_old_lines_are_checked_only_on_request(self) -> None:
      self.git("switch", "--quiet", "main")
      self.commit({"src/Old.java": HEADER + boxed("phase 1")})
      self.git("switch", "--quiet", "--create", "later")
      self.assertEqual(self.names(), [])
      self.assertEqual(self.names(everything=True), ["process-comment"])

   ####################################################
   # A repository can differ when AGENTS.md says why. #
   ####################################################
   def test_difference_allows_a_finding(self) -> None:
      text = "Level: Everything\n\n## Differences\n\n- `private-files`: state is encrypted before it is committed.\n"
      self.commit({"live/terraform.tfstate": "{}\n", "AGENTS.md": text})
      self.assertEqual(self.names(), [])


if __name__ == "__main__":
   unittest.main()
