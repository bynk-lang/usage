-- One row for each day, Worker, actor, route and outcome. Totals only: nothing here, or
-- anywhere else in this Worker, keeps a path, an identity or an address.
CREATE TABLE counts (
  -- UTC, as 2027-01-11.
  day TEXT NOT NULL,
  -- The Worker that ran, by its name on Cloudflare.
  worker TEXT NOT NULL,
  -- The actor the route is for, whether or not the caller proved to be one.
  actor TEXT NOT NULL,
  -- The route as declared, as GET /orders/:id.
  route TEXT NOT NULL,
  outcome TEXT NOT NULL,
  total INTEGER NOT NULL,
  PRIMARY KEY (day, worker, actor, route, outcome)
) WITHOUT ROWID;
