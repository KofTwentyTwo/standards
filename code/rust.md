# Rust

**Set up:** stable Rust pinned in `rust-toolchain.toml`, with `Cargo.lock` committed for libraries too.
Copy [`rustfmt.toml`](../configs/rust/rustfmt.toml), [`clippy.toml`](../configs/rust/clippy.toml) and
[`deny.toml`](../configs/rust/deny.toml), and merge [`Cargo.lints.toml`](../configs/rust/Cargo.lints.toml)
into `Cargo.toml`.

**Check:** `cargo fmt --check && cargo clippy --all-targets --locked -- -D warnings && cargo test --locked && cargo deny check`

## Layout differences

Braces stay on the same line and items are separated by one blank line; stable rustfmt offers nothing
else. The 3-space indent stays. A function ends with a plain expression.

## Rules

- Every comment is a flower box, above modules and items too. No `///` and no `//!`.
- No `unwrap` or `expect` outside tests. A panic means the program itself is wrong.
- Libraries define their errors with `thiserror`. Applications add context with `anyhow`.
- `unsafe` is forbidden. A crate that truly needs it isolates it in one module and explains each block.
- Log with `tracing` and named fields.
- Every spawned task has an owner that waits for it or cancels it.

## Example

```rust
/*
 * Copyright (c) 2026 James Maes (KofTwentyTwo)
 * SPDX-License-Identifier: MIT
 */

//////////////////////////////////////////////////
// Rules for releasing orders to the warehouse. //
//////////////////////////////////////////////////

use crate::model::{CustomerStatus, Order};

////////////////////////////////////////////////////////////////////////////////////
// Decides whether an order can leave the warehouse.                              //
//                                                                                //
// The check lives here, rather than in the shipping page, so that imports follow //
// the same rules as a person clicking Release.                                   //
////////////////////////////////////////////////////////////////////////////////////
#[derive(Debug, Default)]
pub struct OrderReleaseChecker {
   allowed_open_holds: usize,
}

impl OrderReleaseChecker {
   //////////////////////////////////////////////////////////////////////////
   // Returns true when nothing on the order should stop it from shipping. //
   //////////////////////////////////////////////////////////////////////////
   #[must_use]
   pub fn can_release(&self, order: &Order) -> bool {
      ///////////////////////////////////////////////////////////////////////////
      // a customer on hold blocks every order, so check that before the more  //
      // expensive look through the order's own holds.                         //
      ///////////////////////////////////////////////////////////////////////////
      if order.customer_status == CustomerStatus::Hold {
         return false;
      }

      let open_hold_count = order.hold_list.iter().filter(|hold| hold.closed_date.is_none()).count();
      open_hold_count <= self.allowed_open_holds
   }
}
```
