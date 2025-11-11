# Rails 8 + MySQL Online Schema Change Sample

This repository demonstrates how to run online schema changes (OSC) against MySQL 8.0 from a Rails 8.1.1 application. Both Percona Toolkit’s `pt-online-schema-change` and GitHub’s `gh-ost` binaries are baked into the container image, and a set of migration helpers makes it easy to call them from Active Record migrations.

👉 日本語のREADMEは [`README.md`](README.md) を参照してください。

## Why this project exists

- Learn how to evolve a MySQL schema without stopping the application.
- Showcase how modern Rails 8.1 (Propshaft, Hotwire, Solid* components) can coexist with OSC tooling.
- Provide a reproducible Docker Compose stack (Rails + MySQL + OSC tools) that works the same on macOS, Linux, and WSL2.

## Repository layout

| Path | Purpose |
| --- | --- |
| `app/` | Standard Rails MVC + Hotwire code |
| `lib/online_schema_change/` | OSC factory, tool implementations, and migration helpers |
| `config/initializers/online_schema_change.rb` | Loads OSC configuration from environment variables |
| `lib/tasks/online_schema_change.rake` | Tasks for validating `pt-osc` / `gh-ost` |
| `docker/` | MySQL `my.cnf` and seed SQL |
| `docker-compose.yml` | Defines `mysql`, `web`, and `schema_tools` services |
| `bin/docker-entrypoint` | Ensures bundles, waits for MySQL, runs migrations before launching Puma |

## Requirements

- Docker 24+ with Docker Compose v2 (`docker compose` command)
- At least 4 GB RAM free for MySQL + Rails + tooling
- macOS, Linux, or WSL2 host

## Quick start (Docker Compose)

1. Build and boot the stack.
   ```bash
   docker compose up --build -d
   ```
2. Database creation and migrations  
   `bin/docker-entrypoint` automatically runs `db:create` and `db:migrate`. Run manually if needed:
   ```bash
   docker compose exec web bin/rails db:prepare
   ```
3. Visit `http://localhost:3100` in your browser (Puma listens on `0.0.0.0:3000` inside the container).

### Common container commands

```bash
# Rails console
docker compose exec web bin/rails console

# Any Rails task or spec run
docker compose exec web bin/rails <task>

# Shell into the schema_tools helper container
docker compose exec schema_tools bash
```

## How online schema change is wired

`config/initializers/online_schema_change.rb` reads the following variables. When `Rails.env.production?` **and** `USE_ONLINE_SCHEMA_CHANGE=true`, the `online_*` helpers invoke the selected OSC tool; otherwise they fall back to normal Active Record helpers.

| Variable | Example | Description |
| --- | --- | --- |
| `USE_ONLINE_SCHEMA_CHANGE` | `true` | Toggle OSC in production |
| `SCHEMA_CHANGE_TOOL` | `pt-osc` / `gh-ost` | Default tool |
| `SCHEMA_CHANGE_CHUNK_SIZE` | `1000` | Copy chunk size passed to the tool |
| `SCHEMA_CHANGE_MAX_LOAD` | `Threads_running=100` | Upper load threshold |
| `SCHEMA_CHANGE_CRITICAL_LOAD` | `Threads_running=200` | Critical load threshold |

Manage them via `.env` or your deployment secrets. The `schema_tools` container already has both binaries installed so you can dry-run commands interactively.

## Using the migration helpers

Each helper mixes into `ActiveRecord::Migration`. Make sure to call `disable_ddl_transaction!` when performing OSC so the external tool controls the transaction boundaries.

```ruby
class AddStatusToUsers < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def up
    online_add_column :users, :status, :string, limit: 20, default: 'active'
  end

  def down
    online_remove_column :users, :status
  end
end
```

Available helpers:

- `online_add_column`, `online_remove_column`
- `online_add_index`, `online_remove_index`
- `online_change_column`, `online_rename_column`

If OSC is disabled, the helpers transparently call the regular Active Record methods so development remains fast.

## Verification tasks

```bash
# Inspect current configuration
docker compose exec web bin/rails online_schema_change:info

# Rehearse pt-osc / gh-ost
docker compose exec web bin/rails online_schema_change:test_pt_osc
docker compose exec web bin/rails online_schema_change:test_gh_ost
```

Each task creates a throwaway table with 1,000 rows, performs an ALTER via the selected tool, and cleans up—handy for validating credentials, binary log settings, and load thresholds.

## Development workflow tips

- `bin/setup` – installs gems, runs `db:prepare`, cleans logs/tmp, then execs `bin/dev`.
- `bin/docker-entrypoint` – enables jemalloc, waits for MySQL, ensures bundles, and runs `db:create` / `db:migrate` when launching the `web` service.
- `docker/mysql/my.cnf` – enables ROW-based binary logging; adjust here to meet OSC requirements.
- `docker/mysql/init.sql` – seed users/databases or tweak permissions during container boot.

## Troubleshooting

1. **Cannot reach MySQL** – check `docker compose logs mysql` and validate the config under `docker/mysql/my.cnf`.
2. **OSC binary missing** – rerun `docker compose build` and confirm with `docker compose exec web which pt-online-schema-change` / `gh-ost`.
3. **OSC saturates the database** – lower `SCHEMA_CHANGE_CHUNK_SIZE`, `SCHEMA_CHANGE_MAX_LOAD`, or use the verification tasks to find safe values.

## Further reading

- [Percona Toolkit / pt-online-schema-change](https://docs.percona.com/percona-toolkit/pt-online-schema-change.html)
- [gh-ost](https://github.com/github/gh-ost)
- [Rails Guides – Active Record Migrations](https://guides.rubyonrails.org/active_record_migrations.html)
- [MySQL Binary Logging Reference](https://dev.mysql.com/doc/refman/8.0/en/binary-log.html)
