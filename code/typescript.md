# TypeScript, React and CSS

**Set up:** the active Node LTS in `.nvmrc`, and one package manager pinned in `packageManager` with its
lock file. Copy [`eslint.config.mjs`](../configs/typescript/eslint.config.mjs) and extend
[`tsconfig.json`](../configs/typescript/tsconfig.json). ESLint does the formatting; Prettier can't
produce this layout, so don't add it.

**Check:** `npx eslint . --max-warnings 0 && npx tsc --noEmit && npx vitest run --coverage`

## Rules

- The full house layout applies, with the banner comment in JSDoc position so editors show it.
- New code is TypeScript. Plain JavaScript is only for small tool settings.
- No `any`; use `unknown` and narrow it. No `!` without a comment. No floating promises.
- Functions state their return type.
- Check data from the network, storage and the URL with a schema at the edge, and derive the type from it.
- Install from the lock file in CI, with install scripts off unless a package needs them.
- Tests use Vitest. Browser flows use Playwright.

## React

- Function components, one per file, named the same as the file.
- Server data lives in a query library, not in component state. Don't copy props into state.
- An effect is for talking to something outside React. If it only computes a value, compute it while
  rendering.
- Every view that loads data has a loading, an empty and an error state.

## CSS

- Use the project's design tokens for color, spacing and type. No raw values in a component.
- Lay out with grid and flex, sized by content. Style by class, not by id or deep nesting.
- `!important` only to beat a third party, with a comment that names it.

## Example

```typescript
/*
 * Copyright (c) 2026 James Maes (KofTwentyTwo)
 * SPDX-License-Identifier: MIT
 */

import type { Order } from "./Order.js";


/*******************************************************************************
 ** Decides whether an order can leave the warehouse.
 **
 ** The check lives here, rather than in the shipping page, so that imports follow
 ** the same rules as a person clicking Release.
 *******************************************************************************/
export class OrderReleaseChecker
{
   private readonly allowedOpenHolds: number;



   /*******************************************************************************
    ** Allows no open holds unless told otherwise.
    *******************************************************************************/
   public constructor(allowedOpenHolds = 0)
   {
      this.allowedOpenHolds = allowedOpenHolds;
   }



   /*******************************************************************************
    ** Returns true when nothing on the order should stop it from shipping.
    *******************************************************************************/
   public canRelease(order: Order): boolean
   {
      ///////////////////////////////////////////////////////////////////////////
      // a customer on hold blocks every order, so check that before the more  //
      // expensive look through the order's own holds.                         //
      ///////////////////////////////////////////////////////////////////////////
      if(order.customerStatus === "HOLD")
      {
         return (false);
      }

      const openHoldList = order.holdList.filter((hold) => hold.closedDate === null);
      return (openHoldList.length <= this.allowedOpenHolds);
   }
}
```
