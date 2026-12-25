# SQL and migrations

**Set up:** copy [`.sqlfluff`](../configs/sql/.sqlfluff) and set its dialect. In IntelliJ, the
[SQL live templates](../configs/intellij/live-templates/Kingsrook-SQL.xml) write Liquibase changesets.

**Check:** `sqlfluff lint`

## Writing it

- Keywords in upper case, names in `lower_snake_case`, 3-space indent, one column per line.
- Name the columns. No `SELECT *` in code that ships.
- Join with `JOIN ... ON`, and give tables aliases a reader can recognize.
- Pass values as parameters. Never join strings into a query.
- Comments are boxes made of `-`. Lines that Liquibase reads, such as `--changeset`, stay as they are.

## Tables

- Table names are singular: `order_line`.
- Every table has an `id` primary key, `create_date` and `modify_date`.
- Foreign keys are declared, indexed and named for the table they point at: `customer_id`.
- Store times in UTC, money as a decimal with its currency, and never either as text.
- A column is `NOT NULL` unless "unknown" means something. Say what in a column comment.
- Add an index for a query that exists, not one that might.

## Migrations

- Every schema change is a migration in Git, run by the project's tool: Liquibase for QQQ projects.
- Never edit a migration that has run anywhere but your own machine. Write another one.
- One changeset makes one change. Give it a rollback, or a comment saying why there can't be one.
- The old and new versions of the code must both work while a release rolls out. Add the column, move
  the data, switch the code, and drop the old column in a later release.
- Move large amounts of data in batches that can stop and resume.
- Test the migration against a copy with a realistic number of rows, and take a backup first.
- Migrations are always [high risk](../practice/changes.md#risk).

## Example

```sql
--liquibase formatted sql

--changeset james:order-release-hold
-------------------------------------------------------------------
-- a hold stops an order from shipping until somebody closes it. --
-------------------------------------------------------------------
CREATE TABLE order_hold
(
   id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
   create_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
   modify_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
   order_id INTEGER NOT NULL REFERENCES customer_order (id),
   reason VARCHAR(250) NOT NULL,
   closed_date TIMESTAMP
);

CREATE INDEX order_hold_order_id ON order_hold (order_id);
--rollback DROP TABLE order_hold;
```
