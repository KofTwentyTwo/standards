# House style

Every file should look like James wrote it. A reader should not be able to tell which language an
idea came from, which agent typed it, or which year. The style is the Kingsrook style, carried from
Java to every language used here.

Two ideas decide anything this page doesn't cover:

- **The formatter owns the layout.** Never line things up by hand; the next save undoes it.
- **Write for the next reader.** Long names, a header on everything, comments that say why, and room
  for the code to breathe.

Before writing in an existing repository, open two or three neighboring files and match them.

## Header comments

Every type and every method has one, directly above it, private ones included. Say why it exists or
how it behaves. Don't restate the name. Use plain sentences, not `@param` lists, unless a parameter
needs explaining. A short label is fine for a constructor or a plain getter.

```java
/*******************************************************************************
 ** Evaluates orders before they are released to the warehouse, so that a held
 ** order never reaches a picker.
 *******************************************************************************/
public class EvaluateOrdersTransformStep implements AbstractTransformStep
```

The first line is `/` and 79 `*`. Body lines start with ` ** `. The last line is a space, 79 `*` and
`/`. Languages whose tools read only their own documentation comments use those, in the same voice;
the language page says which.

## Comments inside code

Use a flower box, padded so every line is the same length. Write in lower case, the way you would
explain it out loud.

```java
////////////////////////////////////////////////////////////////////////
// the carrier rejects labels older than a day, so rebuild them here  //
// rather than when the order was packed.                             //
////////////////////////////////////////////////////////////////////////
rebuildLabels(shipment);
```

Languages without `//` use their own comment character in the same shape. Comment a block that would
make a reader stop and ask why. Leave obvious code alone.

### What never goes in a comment

- Phases, milestones, gates, tasks, or rule and exception numbers.
- "This commit", "this PR", "as requested", "per review", "now uses", or what the code used to do.
- Who or what wrote it, notes to an agent, or claims that it was tested or approved.
- Code. Delete it; Git remembers.

That belongs in the pull request, the issue or a decision record. These are welcome: a link to an
outside specification or vendor bug that explains the code, and `TODO(#123)` with a real issue number.
When you change a file that already has process comments, clean them up.

## License header

Every source file starts with one. Use the header the repository already has, with the right owner:
QQQ and qbit repositories belong to Kingsrook, others to their own company. New KofTwentyTwo code uses:

```text
/*
 * Copyright (c) 2026 James Maes (KofTwentyTwo)
 * SPDX-License-Identifier: MIT
 */
```

Private code uses `SPDX-License-Identifier: LicenseRef-Proprietary`.

## Layout

- Indent 3 spaces, never tabs. YAML, Terraform and Nix use 2; Go uses tabs.
- Opening braces go on their own line. So do `else`, `catch` and `finally`. Always use braces.
- No space between a keyword and its parenthesis: `if(ready)`, `for(...)`, `catch(...)`.
- Return values are in parentheses: `return (total);`.
- Three blank lines between methods. Never more than one inside a method.
- No line-length limit. Break a long statement by meaning, and start the next line with the `.` or
  the operator.
- UTF-8, LF, one newline at the end, no trailing spaces.

Where a language's own formatter can't do one of these, its page says so and the formatter wins.

## Names

- Long and exact beats short: `unshippedOrderList`, not `orders2`. Single letters are for loop indexes.
- Plurals or a suffix show the shape: `orderList`, `customerById`.
- Booleans read as a statement: `isActive`, `hasOpenHold`.
- One word per idea across a project. Don't mix fetch, load and get.

## Design

- Write the type out. Use `var` or its cousins only when the right-hand side already names the type.
- Prefer chained setters, `new Order().withId(id).withStatus(status)`, over a run of setter calls.
- A method does one job. Around 50 lines is a good ceiling; don't shred it into ten tiny ones either.
- Keep files, network, clock and randomness behind something a test can replace.
- No interface with one implementation, no option nobody asked for.
- Compare values by value, never by reference.
- Return early instead of nesting.

## Errors and logs

- Never swallow an error. If ignoring it is right, a comment says why. Keep the cause when wrapping.
- Log a fixed message plus named values, through the project's logger, never the console.
- `warn`: one thing failed and someone should look. `error`: the system is failing. Most problems are
  `warn`.
- Error messages say what happened and what to do next.

## Generated code

Keep it in a `generated` folder or behind the language's own marker. Never loosen a rule for
hand-written code to make generated code pass.
