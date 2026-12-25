################################################
# Copyright (c) 2026 James Maes (KofTwentyTwo) #
# SPDX-License-Identifier: MIT                 #
################################################

##########################################################################
# Tests for company.py. Every company file kept here has to load, or the #
# next company starts from a broken example.                             #
##########################################################################

import tempfile
import unittest
from pathlib import Path

from company import OWN_COMPANY, load

EXAMPLE = OWN_COMPANY.parent / "templates" / "company" / "company.toml"


class CompanyTest(unittest.TestCase):
   ###########################################################
   # Load the example after replacing one piece of its text. #
   ###########################################################
   def changed(self, old: str, new: str) -> None:
      text = EXAMPLE.read_text(encoding="utf-8")
      self.assertIn(old, text)
      with tempfile.TemporaryDirectory() as folder:
         file = Path(folder) / "company.toml"
         file.write_text(text.replace(old, new), encoding="utf-8")
         load(file)

   def test_own_file_and_example_load(self) -> None:
      self.assertEqual(load().forge.api(), "https://git.kof22.com/api/v1")
      self.assertEqual(load(EXAMPLE).forge.api(), "https://api.github.com")

   def test_misspelled_name_is_refused(self) -> None:
      with self.assertRaisesRegex(ValueError, "unknown aprovals, missing approvals"):
         self.changed("approvals", "aprovals")

   def test_unknown_forge_is_refused(self) -> None:
      with self.assertRaisesRegex(ValueError, "gitlab"):
         self.changed('kind = "github"', 'kind = "gitlab"')


if __name__ == "__main__":
   unittest.main()
