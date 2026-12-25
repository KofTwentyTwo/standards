################################################
# Copyright (c) 2026 James Maes (KofTwentyTwo) #
# SPDX-License-Identifier: MIT                 #
################################################

###########################################################################
# Tests for the settings half of audit.py, with canned answers instead of #
# a forge. The file checks have their own tests.                          #
###########################################################################

import unittest
from typing import Any

from audit import GITEA_MAIN, GITEA_REPOSITORY, GITHUB_MAIN_RULES, GITHUB_REPOSITORY, check_gitea, check_github

NAME = {"full_name": "someone/thing", "description": "A thing."}
GITEA = {
   "repos/someone/thing/branch_protections": [{"rule_name": "main", "status_check_contexts": ["build / gates"], **GITEA_MAIN}],
   "repos/someone/thing/tag_protections": [{"name_pattern": "v*", "whitelist_usernames": ["james"]}],
   "repos/someone/thing/actions/secrets": [],
}
GITHUB = {
   "repos/someone/thing/rulesets": [{"id": 1}, {"id": 2}],
   "repos/someone/thing/rulesets/1": {"enforcement": "active", "target": "branch", "rules": [{"type": rule} for rule in GITHUB_MAIN_RULES]},
   "repos/someone/thing/rulesets/2": {"enforcement": "active", "target": "tag", "rules": []},
   "repos/someone/thing/actions/permissions/workflow": {"default_workflow_permissions": "read"},
}
SCANNING = {"security_and_analysis": {"secret_scanning": {"status": "enabled"}, "secret_scanning_push_protection": {"status": "enabled"}}}


class AuditTest(unittest.TestCase):
   def gitea(self, answers: dict[str, Any] | None = None, **settings: object) -> list[str]:
      return list(check_gitea((GITEA | (answers or {})).get, NAME | GITEA_REPOSITORY | settings))

   def github(self, answers: dict[str, Any] | None = None, **settings: object) -> list[str]:
      return list(check_github((GITHUB | (answers or {})).get, NAME | GITHUB_REPOSITORY | SCANNING | settings))

   def test_good_repositories_have_no_findings(self) -> None:
      self.assertEqual(self.gitea(), [])
      self.assertEqual(self.github(), [])

   def test_wrong_setting_is_named(self) -> None:
      self.assertEqual(self.gitea(has_wiki=True), ["`has_wiki` is True, should be False"])
      self.assertEqual(self.github(allow_merge_commit=True), ["`allow_merge_commit` is True, should be False"])

   def test_unprotected_main(self) -> None:
      self.assertEqual(self.gitea({"repos/someone/thing/branch_protections": []}), ["`main` is not protected"])
      self.assertEqual(len(self.github({"repos/someone/thing/rulesets/1": None})), len(GITHUB_MAIN_RULES))

   #########################################################################
   # A token with too little access must not look like a clean repository. #
   #########################################################################
   def test_hidden_setting_is_not_a_pass(self) -> None:
      self.assertIn("unknown", self.gitea({"repos/someone/thing/branch_protections": None})[0])

   def test_required_checks_and_own_secrets(self) -> None:
      rules = [{"rule_name": "main", "status_check_contexts": [], **GITEA_MAIN}]
      findings = self.gitea({"repos/someone/thing/branch_protections": rules, "repos/someone/thing/actions/secrets": [{"name": "TOKEN"}]})
      self.assertEqual(len(findings), 2)

   def test_bypass_is_reported(self) -> None:
      ruleset = GITHUB["repos/someone/thing/rulesets/1"]
      self.assertEqual(self.github({"repos/someone/thing/rulesets/1": {**ruleset, "bypass_actors": [{"actor_id": 5}]}}), ["somebody can bypass the rules on `main`"])

   def test_mirror_only_has_to_stay_quiet(self) -> None:
      home = "https://git.kof22.com/someone/thing"
      self.assertEqual(self.github({}, homepage=home, has_issues=False, allow_merge_commit=True), [])
      self.assertEqual(len(self.github({}, homepage=home)), 1)


if __name__ == "__main__":
   unittest.main()
