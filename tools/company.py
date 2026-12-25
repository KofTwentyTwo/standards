################################################
# Copyright (c) 2026 James Maes (KofTwentyTwo) #
# SPDX-License-Identifier: MIT                 #
################################################

###############################################################################
# Reads the file that says how one company's repositories are set up, so that #
# the same tools work for every company without knowing anything about them.  #
###############################################################################

import re
import tomllib
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, TypeVar
from urllib.parse import urlsplit

OWN_COMPANY = Path(__file__).resolve().parents[1] / "company.toml"


#####################################################################
# Where the repositories live, and what a merge into them asks for. #
# The first protected branch is the one pull requests are made to.  #
#####################################################################
@dataclass(frozen=True)
class Forge:
   kind: str
   url: str
   protected: list[str]
   approvals: int

   def api(self) -> str:
      if self.kind == "gitea":
         return f"{self.url}/api/v1"
      return "https://api.github.com" if self.host() == "github.com" else f"{self.url}/api/v3"

   def host(self) -> str:
      return urlsplit(self.url).hostname or ""


##########################################################################
# What a repository holds besides the files every company's repositories #
# have, and the parts of its README, in order.                           #
##########################################################################
@dataclass(frozen=True)
class Contents:
   files: list[str]
   readme: list[str]


###########################################################################
# Where pipelines are kept. They aren't required when the forge runs them #
# for every repository by itself.                                         #
###########################################################################
@dataclass(frozen=True)
class Pipeline:
   folders: list[str]
   required: bool
   retired: list[str]


@dataclass(frozen=True)
class Comments:
   never: list[str]


@dataclass(frozen=True)
class Settings:
   repository: dict[str, Any] = field(default_factory=dict[str, Any])
   branch: dict[str, Any] = field(default_factory=dict[str, Any])


@dataclass(frozen=True)
class Company:
   name: str
   forge: Forge
   repository: Contents
   pipeline: Pipeline
   comments: Comments
   settings: Settings


SECTIONS: dict[str, type] = {"forge": Forge, "repository": Contents, "pipeline": Pipeline, "comments": Comments, "settings": Settings}
Section = TypeVar("Section")


#######################################################################
# Builds one section. A misspelled name stops here, because otherwise #
# a check would quietly look for the wrong thing.                     #
#######################################################################
def section(kind: type[Section], table: dict[str, Any], name: str) -> Section:  # noqa: UP047
   known = set(kind.__annotations__)
   unknown, missing = table.keys() - known, known - table.keys()
   if unknown or missing:
      problems = [f"unknown {entry}" for entry in sorted(unknown)] + [f"missing {entry}" for entry in sorted(missing)]
      raise ValueError(f"{name}: {', '.join(problems)}")
   return kind(**table)


def load(path: Path = OWN_COMPANY) -> Company:
   table = tomllib.loads(path.read_text(encoding="utf-8"))
   for name, kind in SECTIONS.items():
      table[name] = section(kind, table.get(name, {}), f"{path.name} [{name}]")

   company = section(Company, table, path.name)
   if company.forge.kind not in {"gitea", "github"}:
      raise ValueError(f"{path.name} [forge]: kind is gitea or github, not {company.forge.kind}")
   for pattern in company.comments.never:
      re.compile(pattern)
   return company
