# Bynk Usage

Counts requests to a Bynk Worker by the kind of caller. Every HTTP route in Bynk says
which actor it is `by`, so this needs no tracking code in the Worker it counts.

It is an experiment, and may change or go.

**For now, each copy counts one API.** Cloudflare doesn't say which route or actor a run
was for, so `deploy.sh` builds in a list read from that API's source. The list is
temporary. The aim is for a Worker to report its own route and actor, which needs a change
to Bynk. One copy could then count every Bynk Worker in a Cloudflare account, with no list.

## What it keeps

One total for each day (UTC), Worker, actor, declared route and outcome. It never keeps or
logs a path, an identity, a header or an address. The database is in the EU, and the
Worker has no address of its own.

| Outcome | Means |
| --- | --- |
| `answered` | anything under 400 |
| `refused` | 401 or 403 |
| `rejected` | any other 4xx |
| `failed` | 5xx, a fault, or a run Cloudflare stopped |
| `cancelled` | the caller went away before the answer |

The actor is the one the route is for. A `refused` request to a `Clerk` route came from
someone who didn't prove to be a clerk.

Runs that aren't a request from outside have a row of their own, so that every run is
counted somewhere: `(background)` for scheduled jobs, timers and queues, `(internal)` for
Bynk calling one of the Worker's agents, and `(unknown)` for a path no route takes.

## Deploy it

By hand, from a machine signed in to Cloudflare, with Python 3 and the Bynk in
`BYNK_VERSION` or later. Tail Workers need Workers Paid.

```sh
CLOUDFLARE_ACCOUNT_ID=<the account of the API> ./deploy.sh ../my-usage ../my-api/src
```

It reads the API's routes and actors from its source. They go into the deployed Worker and
nowhere in this checkout. Each route must be for exactly one actor. Keep `../my-usage` in a
repository of your own, and commit the `bynk.deploy.lock` it writes there.

Only then add this to the API's `bynk.toml`, and deploy the API. Cloudflare refuses a deploy
that names a Worker the account doesn't have.

```toml
[deploy]
tail_consumers = ["foreign(\"bynk-usage\")"]
```

To check the totals, send a known number of requests and compare:

```sh
tools/known-requests.sh https://api.example.com "7 /health 200" "3 /orders/export 401"
```

## Read the totals

In the Cloudflare dashboard, open the D1 database `bynk-usage-store` and its console:

```sql
SELECT worker, actor, route, outcome, sum(total) AS total
FROM counts GROUP BY worker, actor, route, outcome ORDER BY total DESC;
```

## When the API's routes change

Run `deploy.sh` again. Until then, a new route's requests count as `(unknown)`.

## Remove it

Take `foreign("bynk-usage")` out of the other project's `tail_consumers` and deploy that
first. Then delete the Worker `bynk-usage` and the database `bynk-usage-store`.

## Work on it

```sh
bynk test .
bynk fmt --check .
```

## Licence

[MIT](LICENSE-MIT) or [Apache 2.0](LICENSE-APACHE), as you prefer.
