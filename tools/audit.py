################################################
# Copyright (c) 2026 James Maes (KofTwentyTwo) #
# SPDX-License-Identifier: MIT                 #
################################################

##################################################################################
# Compares every repository on a forge with the settings a company asks for, and #
# runs the file checks on its default branch. It only ever reads.                #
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
from company import OWN_COMPANY, Company, Settings, load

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

GITEA_BRANCH = {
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

GITHUB_BRANCH_RULES = ("deletion", "non_fast_forward", "pull_request", "required_signatures", "required_status_checks")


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


def check_gitea(fetch: Fetch, repository: Json, company: Company) -> Iterator[str]:
   path = f"repos/{repository['full_name']}"
   yield from differences(repository, GITEA_REPOSITORY | company.settings.repository)
   if not repository.get("description"):
      yield "has no description"

   rules = fetch(f"{path}/branch_protections")
   if rules is None:
      yield "branch protection is unknown, the token can't read it"
   else:
      for branch in company.forge.protected:
         rule = next((rule for rule in rules if rule["rule_name"] == branch), None)
         if rule is None:
            yield f"`{branch}` is not protected"
            continue
         yield from differences(rule, GITEA_BRANCH | company.settings.branch)
         if not rule.get("status_check_contexts"):
            yield f"no check is required before a merge into `{branch}`"
         if rule.get("required_approvals", 0) < company.forge.approvals:
            yield f"`{branch}` asks for too few approvals, should be {company.forge.approvals}"

   tags = fetch(f"{path}/tag_protections")
   if tags is not None and not any(tag["name_pattern"] == "v*" and tag["whitelist_usernames"] for tag in tags):
      yield "anybody can create `v*` tags"

   secrets = fetch(f"{path}/actions/secrets")
   if secrets:
      yield "has secrets of its own; they belong to the organization"


############################################################################
# Looks at the rules that apply to one branch, whoever set them. A branch  #
# protected the older way shows no rules here, and an ordinary token can't #
# read which ones it has.                                                  #
############################################################################
def check_github_branch(fetch: Fetch, path: str, branch: str, company: Company, own_rules: dict[str, Any]) -> Iterator[str]:
   rules: list[Json] = fetch(f"{path}/rules/branches/{branch}") or []
   if not rules:
      details: dict[str, Any] = fetch(f"{path}/branches/{branch}") or {}
      yield f"`{branch}` is protected the older way, so its rules are unknown" if details.get("protected") else f"`{branch}` is not protected"
      return

   found = {rule["type"] for rule in rules}
   for name in GITHUB_BRANCH_RULES:
      if name not in found and own_rules.get(name, True):
         yield f"no rule on `{branch}` has `{name}`"

   approvals = max((rule["parameters"]["required_approving_review_count"] for rule in rules if rule["type"] == "pull_request"), default=0)
   if approvals < company.forge.approvals:
      yield f"`{branch}` asks for too few approvals, should be {company.forge.approvals}"


def check_github(fetch: Fetch, repository: Json, company: Company) -> Iterator[str]:
   path = f"repos/{repository['full_name']}"

   #####################################################################
   # a mirror only has to stay out of the way, so that nobody opens an #
   # issue or runs a build in the wrong place.                         #
   #####################################################################
   if company.forge.kind == "gitea" and company.forge.host() in (repository.get("homepage") or ""):
      yield from differences(repository, {"has_issues": False, "has_wiki": False, "has_projects": False})
      return

   own_settings = company.settings if company.forge.kind == "github" else Settings()
   yield from differences(repository, GITHUB_REPOSITORY | own_settings.repository)
   if not repository.get("description"):
      yield "has no description"

   scanning: dict[str, Any] = repository.get("security_and_analysis") or {}
   for name in ("secret_scanning", "secret_scanning_push_protection"):
      if scanning.get(name, {}).get("status") != "enabled":
         yield f"`{name}` is not on"

   for branch in company.forge.protected:
      yield from check_github_branch(fetch, path, branch, company, own_settings.branch)

   summaries: list[Json] = fetch(f"{path}/rulesets") or []
   rulesets: list[Json] = [fetch(f"{path}/rulesets/{summary['id']}") for summary in summaries]
   active: list[Json] = [ruleset for ruleset in rulesets if ruleset and ruleset["enforcement"] == "active"]
   if any(ruleset.get("bypass_actors") for ruleset in active if ruleset["target"] == "branch"):
      yield "somebody can bypass the branch rules"
   if not any(ruleset["target"] == "tag" for ruleset in active):
      yield "anybody can create `v*` tags"

   permissions = fetch(f"{path}/actions/permissions/workflow")
   if permissions and permissions["default_workflow_permissions"] != "read":
      yield "actions can write by default"


#############################################################################
# Runs the same checks a pull request gets, on a fresh copy of that branch. #
# The token goes in through the environment, where other programs on the    #
# machine can't read it from the command line.                              #
#############################################################################
def check_files(repository: Json, company: Company, token: str) -> Iterator[str]:
   environment = dict(os.environ, GIT_TERMINAL_PROMPT="0")
   if token:
      login = base64.b64encode(f"audit:{token}".encode()).decode()
      environment |= {"GIT_CONFIG_COUNT": "1", "GIT_CONFIG_KEY_0": "http.extraHeader", "GIT_CONFIG_VALUE_0": f"Authorization: Basic {login}"}

   with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
      command = ["git", "clone", "--quiet", "--depth", "1", repository["clone_url"], folder]
      if subprocess.run(command, env=environment, capture_output=True, check=False).returncode:  # noqa: S603
         yield "could not be cloned"
         return
      for finding in check(Repository(Path(folder), "HEAD"), company):
         yield f"{finding.name}: {finding.message}"


########################################################################
# An organization is asked for as one, because asking for it as a user #
# leaves out its private repositories.                                 #
########################################################################
def repositories(fetch: Fetch, owner: str) -> Iterator[Json]:
   page = 1
   kind = "users" if fetch(f"orgs/{owner}") is None else "orgs"
   while found := fetch(f"{kind}/{owner}/repos?limit=50&per_page=50&page={page}"):
      yield from (repository for repository in found if not (repository["archived"] or repository["fork"] or repository.get("mirror") or repository.get("empty")))
      page += 1


def main() -> int:
   parser = argparse.ArgumentParser(description="Compares every repository of a company with its standards.")
   parser.add_argument("owners", nargs="+", help="users or organizations to look at")
   parser.add_argument("--company", type=Path, default=OWN_COMPANY, help="the company's settings (default: the company.toml beside these tools)")
   parser.add_argument("--mirrors", action="store_true", help="look at the copies on GitHub instead of the company's own forge")
   parser.add_argument("--only", help="look at one repository, by name")
   arguments = parser.parse_args()

   company = load(arguments.company)
   github = arguments.mirrors or company.forge.kind == "github"
   token = os.environ.get("AUDIT_TOKEN", "")
   fetch = fetcher("https://api.github.com" if arguments.mirrors else company.forge.api(), token)
   check_settings = check_github if github else check_gitea

   total = 0
   for owner in arguments.owners:
      for summary in repositories(fetch, owner):
         if arguments.only not in {None, summary["name"]}:
            continue
         repository = fetch(f"repos/{summary['full_name']}") or summary
         findings = list(check_settings(fetch, repository, company))
         status = fetch(f"repos/{repository['full_name']}/commits/{repository['default_branch']}/status")
         if status and status["state"] in {"failure", "error"}:
            findings.append(f"the last build of `{repository['default_branch']}` failed")
         findings += check_files(repository, company, token)

         total += len(findings)
         if findings:
            sys.stdout.write(f"\n## {repository['full_name']}\n\n" + "".join(f"- {finding}\n" for finding in findings))

   sys.stdout.write(f"\n{total} to fix\n" if total else "All good\n")
   return 1 if total else 0


if __name__ == "__main__":
   sys.exit(main())
