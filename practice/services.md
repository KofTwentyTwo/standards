# Services

Anything that runs without a person watching: APIs, workers, scheduled jobs, MCP servers.

## Shape

- Start with one service and one database. Split only when a part has to scale, deploy or fail alone.
- All settings come from the environment. The service checks them when it starts and refuses to run with
  a bad one, saying which.
- It starts in any order, waits for what it needs, and finishes the work in hand when told to stop.
- Keep nothing important on local disk or only in memory.

## APIs

- Describe the API in OpenAPI, kept in the repository and checked in CI against the running service.
- Paths are plural nouns: `/orders/123/holds`. Names in JSON are `camelCase`. Times are ISO 8601 in UTC.
- Every list has a page size limit.
- Errors have one shape: a stable code, a sentence for a person, and the request's id.
- Adding a field is safe. Removing or changing one needs a new version, with the old one kept until
  nobody calls it.
- A request that creates or charges something accepts an idempotency key, so a retry is harmless.
- Check who is asking and what they may see on every request. Limit how often anyone can ask.

## Calling something else

Set a timeout on every call. Retry only what is safe to repeat, a few times, waiting longer each time
with some randomness. When the other side stays down, stop calling for a while and say so clearly.

## Jobs, events and messages

- Assume every message arrives twice, late or out of order. Handling it again changes nothing.
- A message that keeps failing moves aside with its error, and somebody is told.
- A job records when it last succeeded. Alert on silence, not only on failure.
- Two copies of a scheduled job never run at once.
- Write down a protocol between two programs before building either side: every message, its limits, its
  version, and what a stranger's version does. Keep sample messages both sides test against.

## MCP servers

- Each tool does one clear thing and says what it changes. Reading and writing are separate tools.
- Return little by default, with a way to ask for more.
- Treat everything the model sends as untrusted. The server's own permissions set the limits.
- Never return a secret.

## Logs, measurements and health

- Logs are structured, one event per line, with the request's id carried through every service.
- Measure how many requests, how many fail and how long they take. Add a number for the thing the
  business cares about, such as orders released.
- `/health/live` says the process works. `/health/ready` says it can do its job now.
- Every service has a short runbook: what it does, how to tell it is broken, how to restart, roll back
  and restore it.

## Deploying

The same image moves through every environment. Migrations run first and work with the old version.
Going back takes one step and has been tried.
