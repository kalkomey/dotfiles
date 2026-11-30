# 0021. Databases and services run in docker-compose, not on the machine

- Status: Accepted
- Date: 2026-11-30

## Context

[0006](0006-brewfile-holds-system-packages-only.md) kept `mysql@8.4` (pinned) and `postgres` ("unused today, here to
try out") in the Brewfile, and `databases/install.sh` force-linked both for their headers. Our existing apps use MySQL
and our new ones use PostgreSQL, but every application ships a docker-compose file that runs its own database, so
nothing uses the local servers. They cost an install on every machine (Linux included), a major-version bump on
`brew upgrade` for `postgres`, and a post-install `initdb` that fails on machines without an `en_US.UTF-8` locale.

## Decision

We will not install MySQL or PostgreSQL with Homebrew. `mysql@8.4` and `postgres` leave the Brewfile, and the
`databases/` topic (which only force-linked them) is deleted along with its step in `bin/dot`. `memcached` and `redis` leave too.
Databases and services run in each application's docker-compose file.

## Alternatives considered

- **Keep them for client headers (the `mysql2` and `pg` gems)**: apps build and run in their containers, so the host
  never compiles those gems. Anyone who does can `brew install` the client library themselves.
- **Pin `postgres` to a `postgresql@NN` formula**: still an unused server on every machine.

## Consequences

- A shorter Brewfile and no `databases` step; Linux installs skip a formula that needed a locale it often lacks.
- `bundle install` on the host fails to build `mysql2` or `pg` unless you add the client library. Use the container.
- redis was checked in newt, kegs, kelp and slingshot: each compose file runs its own and the app reaches it through
  `REDIS_URL`. None of them use memcached (no compose service, no `dalli`). Another app that wants a local one can add it
  to its compose file.
