# Go

**Set up:** one of the two newest Go releases, named in `go.mod`. Copy
[`.golangci.yml`](../configs/go/.golangci.yml).

**Check:** `golangci-lint fmt --diff && golangci-lint run && go test -race ./... && govulncheck ./...`

## Layout differences

The layout is exactly what gofmt produces: tabs, braces on the same line, a space after `if`, one blank
line between functions, no parentheses around a returned value. The rest of the house style applies.

## Rules

- Header comments are banners, because gofmt rewrites a flower box above a declaration. They needn't start
  with the name, as Go habit has it.
- Wrap errors with what you were doing: `fmt.Errorf("load order %d: %w", id, err)`. Compare them with
  `errors.Is` and `errors.As`.
- Log with `log/slog`, using keys and values.
- Pass `context.Context` first to anything that waits. Every goroutine has a known way to stop.
- Accept interfaces, return structs, and define an interface where it is used.
- Names are full words even though Go habit is short. A receiver may be one letter.
- Tests are table tests from the standard library.

## Example

```go
/*
 * Copyright (c) 2026 James Maes (KofTwentyTwo)
 * SPDX-License-Identifier: MIT
 */

/*******************************************************************************
 ** Rules for releasing orders to the warehouse.
 *******************************************************************************/
package orders

/*******************************************************************************
 ** Decides whether an order can leave the warehouse.
 **
 ** The check lives here, rather than in the shipping page, so that imports follow
 ** the same rules as a person clicking Release.
 *******************************************************************************/
type ReleaseChecker struct {
	AllowedOpenHolds int
}

/*******************************************************************************
 ** Returns true when nothing on the order should stop it from shipping.
 *******************************************************************************/
func (c ReleaseChecker) CanRelease(order Order) bool {
	///////////////////////////////////////////////////////////////////////////
	// a customer on hold blocks every order, so check that before the more  //
	// expensive look through the order's own holds.                         //
	///////////////////////////////////////////////////////////////////////////
	if order.CustomerStatus == CustomerStatusHold {
		return false
	}

	openHoldCount := 0
	for _, hold := range order.HoldList {
		if hold.ClosedDate == nil {
			openHoldCount++
		}
	}

	return openHoldCount <= c.AllowedOpenHolds
}
```
