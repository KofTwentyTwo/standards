################################################
# Copyright (c) 2026 James Maes (KofTwentyTwo) #
# SPDX-License-Identifier: MIT                 #
################################################

##################################################################################
# Compares every repository on a forge with the settings the standards ask for,  #
# and runs the file checks on its main branch. It only ever reads.               #
#                                                                                #
# The report names weaknesses, so run it from a private repository. Put a        #
# read-only token in AUDIT_TOKEN. Settings a token can't see are reported as     #
# unknown rather than passed.                                                    #
##################################################################################

import argparse
import base64
import json
import os
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
from collections.abc import Callable, Iterator
from pathlib import Path
from typing import Any

from check import Repository, check

Json = Any
Fetch = Callable[[str], Json]

GITEA_REPOSITORY = {
   "default_branch": "main",
   "has_issues": True,
   "has_wiki": False,
   "has_projects": False,
   "has_actions": True,
   "allow_squash_merge": True,
   "allow_merge_commits": False,
   "allow_rebase": False,
   "allow_rebase_explicit": False,
   "allow_fast_forward_only_merge": False,
   "allow_manual_merge": False,
   "default_delete_branch_after_merge": True,
}

GITEA_MAIN = {
   "enable_push": False,
   "enable_force_push": False,
   "enable_status_check": True,
   "enable_merge_whitelist": True,
   "enable_bypass_allowlist": False,
   "block_on_outdated_branch": True,
   "block_on_rejected_reviews": True,
   "block_admin_merge_override": True,
   "require_signed_commits": True,
}

GITHUB_REPOSITORY = {
   "default_branch": "main",
   "has_issues": True,
   "has_wiki": False,
   "has_projects": False,
   "allow_squash_merge": True,
   "allow_merge_commit": False,
   "allow_rebase_merge": False,
   "delete_branch_on_merge": True,
}

GITHUB_MAIN_RULES = ("deletion", "non_fast_forward", "pull_request", "required_signatures", "required_status_checks")


###############################################################################
# Reads JSON from the forge. A setting that can't be read comes back as None. #
###############################################################################
def fetcher(api: str, token: str) -> Fetch:
   def fetch(path: str) -> Json:
      request = urllib.request.Request(f"{api}/{path}", headers={"Accept": "application/json"})  # noqa: S310
      if token:
         request.add_header("Authorization", f"Bearer {token}")
      try:
         with urllib.request.urlopen(request, timeout=30) as response:  # noqa: S310
            return json.load(response)
      except urllib.error.HTTPError as error:
         if error.code in {401, 403, 404}:
            return None
         raise

   return fetch


#############################################################
# Lists the settings that differ from what they ought to be #
#############################################################
def differences(actual: Json, expected: dict[str, Any]) -> Iterator[str]:
   for name, value in expected.items():
      if actual.get(name) != value:
         yield f"`{name}` is {actual.get(name)}, should be {value}"


def check_gitea(fetch: Fetch, repository: Json) -> Iterator[str]:
   path = f"repos/{repository['full_name']}"
   yield from differences(repository, GITEA_REPOSITORY)
   if not repository.get("description"):
      yield "has no description"

   rules = fetch(f"{path}/branch_protections")
   if rules is None:
      yield "branch protection is unknown, the token can't read it"
   else:
      main = next((rule for rule in rules if rule["rule_name"] == "main"), None)
      if main is None:
         yield "`main` is not protected"
      else:
         yield from differences(main, GITEA_MAIN)
         if not main.get("status_check_contexts"):
            yield "no check is required before a merge"

   tags = fetch(f"{path}/tag_protections")
   if tags is not None and not any(tag["name_pattern"] == "v*" and tag["whitelist_usernames"] for tag in tags):
      yield "`v*` tags are not limited to James"

   secrets = fetch(f"{path}/actions/secrets")
   if secrets:
      yield "has secrets of its own; they belong to the organization"


def check_github(fetch: Fetch, repository: Json) -> Iterator[str]:
   path = f"repos/{repository['full_name']}"

   #######################################################################
   # a mirror only has to stay out of the way, so that nobody opens an   #
   # issue or runs a build in the wrong place.                           #
   #######################################################################
   if "git.kof22.com" in (repository.get("homepage") or ""):
      yield from differences(repository, {"has_issues": False, "has_wiki": False, "has_projects": False})
      return

   yield from differences(repository, GITHUB_REPOSITORY)
   if not repository.get("description"):
      yield "has no description"

   scanning: dict[str, Any] = repository.get("security_and_analysis") or {}
   for name in ("secret_scanning", "secret_scanning_push_protection"):
      if scanning.get(name, {}).get("status") != "enabled":
         yield f"`{name}` is not on"

   summaries: list[Json] = fetch(f"{path}/rulesets") or []
   rulesets: list[Json] = [fetch(f"{path}/rulesets/{summary['id']}") for summary in summaries]
   active: list[Json] = [ruleset for ruleset in rulesets if ruleset and ruleset["enforcement"] == "active"]
   branch: list[Json] = [ruleset for ruleset in active if ruleset["target"] == "branch"]
   found = {rule["type"] for ruleset in branch for rule in ruleset["rules"]}
   for rule in GITHUB_MAIN_RULES:
      if rule not in found:
         yield f"no ruleset on `main` has `{rule}`"
   if any(ruleset.get("bypass_actors") for ruleset in branch):
      yield "somebody can bypass the rules on `main`"
   if not any(ruleset["target"] == "tag" for ruleset in active):
      yield "`v*` tags are not limited to James"

   permissions = fetch(f"{path}/actions/permissions/workflow")
   if permissions and permissions["default_workflow_permissions"] != "read":
      yield "actions can write by default"


#################################################################################
# Runs the same checks a pull request gets, on a fresh copy of the main branch. #
# The token goes in through the environment, where other programs on the        #
# machine can't read it from the command line.                                  #
#################################################################################
def check_files(repository: Json, token: str) -> Iterator[str]:
   environment = dict(os.environ, GIT_TERMINAL_PROMPT="0")
   if token:
      login = base64.b64encode(f"audit:{token}".encode()).decode()
      environment |= {"GIT_CONFIG_COUNT": "1", "GIT_CONFIG_KEY_0": "http.extraHeader", "GIT_CONFIG_VALUE_0": f"Authorization: Basic {login}"}

   with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
      command = ["git", "clone", "--quiet", "--depth", "1", repository["clone_url"], folder]
      if subprocess.run(command, env=environment, capture_output=True, check=False).returncode:  # noqa: S603
         yield "could not be cloned"
         return
      for finding in check(Repository(Path(folder), "HEAD")):
         yield f"{finding.name}: {finding.message}"


def repositories(fetch: Fetch, owner: str) -> Iterator[Json]:
   page = 1
   while found := fetch(f"users/{owner}/repos?limit=50&per_page=50&page={page}"):
      yield from (repository for repository in found if not (repository["archived"] or repository["fork"] or repository.get("mirror") or repository.get("empty")))
      page += 1


def main() -> int:
   parser = argparse.ArgumentParser(description="Compares every repository with the standards.")
   parser.add_argument("owners", nargs="+", help="users or organizations to look at")
   parser.add_argument("--forge", choices=("gitea", "github"), default="gitea")
   parser.add_argument("--only", help="look at one repository, by name")
   arguments = parser.parse_args()

   gitea = arguments.forge == "gitea"
   token = os.environ.get("AUDIT_TOKEN", "")
   fetch = fetcher("https://git.kof22.com/api/v1" if gitea else "https://api.github.com", token)
   check_settings = check_gitea if gitea else check_github

   total = 0
   for owner in arguments.owners:
      for summary in repositories(fetch, owner):
         if arguments.only not in {None, summary["name"]}:
            continue
         repository = fetch(f"repos/{summary['full_name']}") or summary
         findings = list(check_settings(fetch, repository))
         status = fetch(f"repos/{repository['full_name']}/commits/{repository['default_branch']}/status")
         if status and status["state"] in {"failure", "error"}:
            findings.append("the last build of the main branch failed")
         findings += check_files(repository, token)

         total += len(findings)
         if findings:
            sys.stdout.write(f"\n## {repository['full_name']}\n\n" + "".join(f"- {finding}\n" for finding in findings))

   sys.stdout.write(f"\n{total} to fix\n" if total else "All good\n")
   return 1 if total else 0


if __name__ == "__main__":
   sys.exit(main())
