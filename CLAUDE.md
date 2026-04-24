# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

All commands must be run from the `source/` subdirectory.

```bash
cd source

# Install Elixir dependencies
mix deps.get

# Install JS dependencies
npm install --prefix assets

# Create and migrate the database
mix ecto.setup        # create + migrate + seed
mix ecto.migrate      # migrate only
mix ecto.reset        # drop + recreate + migrate + seed

# Start development server (http://localhost:4000)
mix phx.server
# or interactively:
iex -S mix phx.server

# Run tests
mix test

# Run a single test file
mix test test/path/to/test_file.exs

# Type-check / compile with warnings as errors
mix compile --warnings-as-errors

# Format code
mix format

# Build assets for production
mix assets.build
mix assets.deploy   # minified
```

## Environment

- `DATABASE_URL` — PostgreSQL connection string (required; overrides dev defaults when set)
  - Example: `postgres://user:pass@localhost:5432/quip_cloud_dev`
- `SECRET_KEY_BASE` — required in production (`mix phx.gen.secret` to generate)
- `PORT` — HTTP port (default: 4000)

## Architecture

Full-stack Elixir/Phoenix application with Phoenix LiveView for real-time UI.

**Frontend:** Phoenix LiveView (server-rendered reactive UI), Tailwind CSS v4 + DaisyUI, d3-cloud for organic phrase-cloud layout (via a LiveView JS Hook)

**Backend:** Phoenix 1.8, Ecto + PostgreSQL, Phoenix.PubSub for real-time broadcasts

**Auth:** Session-based (username + password, bcrypt). The first registered user is automatically made admin.

**Roles:**
- `admin` — can create clouds, grant/revoke user access, edit/delete phrases
- `user` — can view and interact with clouds they've been granted access to, add phrases, increment counts

**Contexts:**
- `QuipCloud.Accounts` — user management and authentication (`lib/quip_cloud/accounts/`)
- `QuipCloud.Clouds` — cloud and access management (`lib/quip_cloud/clouds/`)
- `QuipCloud.Phrases` — phrase CRUD, counting, increment history (`lib/quip_cloud/phrases/`)

**Database schema:**
- `users` — id, username (unique), password_hash, role, timestamps
- `clouds` — id, slug (unique, URL-safe), name, created_by_id, timestamps
- `cloud_accesses` — composite PK (user_id, cloud_id), granted_by_id, inserted_at
- `phrases` — id, text (max 1024), cloud_id, created_by_id, timestamps
- `phrase_counts` — phrase_id (PK), total_count (denormalised total, always = sum of increments)
- `phrase_increments` — id, phrase_id, user_id, inserted_at (full history)

**Routes:**
- `GET/POST /login` — session controller
- `GET/POST /register` — registration controller
- `DELETE /logout` — session controller
- `GET /` — HomeLive (list accessible clouds)
- `GET /:slug` — CloudLive (phrase cloud, real-time via PubSub)
- `GET /admin` — AdminLive (create clouds, manage users)
- `GET /admin/clouds/:slug` — AdminCloudLive (edit phrases, manage access)

**Real-time:** Incrementing or adding a phrase broadcasts `{:phrases_updated, phrases}` over `Phoenix.PubSub` on topic `"cloud:<slug>"`. All CloudLive processes subscribed to that topic re-render, which triggers the WordCloud JS hook to re-layout the SVG.

**Word cloud hook:** `source/assets/js/hooks/word_cloud.js` — reads phrase data from `data-phrases` attribute (JSON), uses d3-cloud for layout, renders an SVG. Phrase clicks push `"increment"` events back to the LiveView.
