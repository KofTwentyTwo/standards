# Python

**Set up:** Python 3.13 or later, managed by uv with `uv.lock` committed. Copy
[`ruff.toml`](../configs/python/ruff.toml) and
[`pyrightconfig.json`](../configs/python/pyrightconfig.json).

**Check:** `uv run ruff format --check . && uv run ruff check . && uv run pyright && uv run pytest`

## Layout differences

Python has no braces, and ruff decides the blank lines: two between top-level definitions, one between
methods. The 3-space indent stays. `return` takes no parentheses.

## Rules

- Header comments are docstrings. Comments in code are flower boxes made of `#`.
- Every function has full type hints, and pyright runs in strict mode.
- Log through `LOG = logging.getLogger(__name__)` with values in `extra`. Never `print`, except for the
  output of a command-line tool.
- Use `pathlib` for paths and argument lists for commands, never `shell=True`.
- Use dataclasses for data. Catch the exception you expect, not all of them.
- A one-file script keeps its dependencies in its own header and runs with `uv run`.
- Tests use pytest.

## Example

```python
# Copyright (c) 2026 James Maes (KofTwentyTwo)
# SPDX-License-Identifier: MIT
"""Rules for releasing orders to the warehouse."""

from dataclasses import dataclass

from orders.model import CustomerStatus, Order


@dataclass(frozen=True)
class OrderReleaseChecker:
   """Decides whether an order can leave the warehouse.

   The check lives here, rather than in the shipping page, so that imports follow the
   same rules as a person clicking Release.
   """

   allowed_open_holds: int = 0

   def can_release(self, order: Order) -> bool:
      """Return True when nothing on the order should stop it from shipping."""
      #########################################################################
      # a customer on hold blocks every order, so check that before the more  #
      # expensive look through the order's own holds.                         #
      #########################################################################
      if order.customer_status is CustomerStatus.HOLD:
         return False

      open_hold_list = [hold for hold in order.hold_list if hold.closed_date is None]
      return len(open_hold_list) <= self.allowed_open_holds
```
