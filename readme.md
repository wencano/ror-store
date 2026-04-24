# ror-store

A small **Ruby on Rails** CRM-style app for learning: **products**, **customers**, **orders** with **line items**, **cookie-based sessions**, **order PDFs**, and **email** with PDF attachment. Product requirements and acceptance criteria live in [`prd.md`](prd.md).

---

## Architecture (logical)

Browser talks to Rails (server-rendered UI + Hotwire-friendly forms). Persistence is relational; mail and PDF are app features, not separate services in v1.

```mermaid
flowchart TB
    subgraph client [Client]
        B[Browser]
    end
    subgraph rails [Rails app]
        R[Router]
        C[Controllers]
        V[Views / Turbo]
        AR[Active Record models]
        AM[Action Mailer]
        PDF[PDF generator]
    end
    subgraph data [Data & mail]
        DB[(PostgreSQL / SQLite dev)]
        SMTP[SMTP or dev mail sink]
    end
    B --> R
    R --> C
    C --> V
    C --> AR
    C --> PDF
    C --> AM
    AR --> DB
    AM --> SMTP
```

---

## Sequence: HTTP request through Rails (typical page)

```mermaid
sequenceDiagram
    participant B as Browser
    participant P as Puma / Rack
    participant Rt as routes.rb
    participant Ct as Controller
    participant M as Model
    participant Db as Database
    participant Vw as View

    B->>P: GET /resource
    P->>Rt: dispatch
    Rt->>Ct: action
    Ct->>M: query / authorize
    M->>Db: SQL
    Db-->>M: rows
    M-->>Ct: records
    Ct->>Vw: render template
    Vw-->>Ct: HTML
    Ct-->>P: 200 + body
    P-->>B: response
```

---

## Prerequisites

- **Ruby** and **Bundler** (version pinned in `.ruby-version` / `Gemfile` when the app is generated).
- **PostgreSQL** recommended for production; **SQLite** acceptable for local dev if documented in this README once chosen.
- **Node** / **Yarn** only if the Rails app uses jsbundling or similar (follow `package.json` when present).

---

## Setup

Use the **Ruby version** from [`.ruby-version`](.ruby-version) / [`.tool-versions`](.tool-versions) (e.g. `asdf install` in the project root).

```bash
cd ror-store
make setup    # bundle install + db:prepare + clear logs/tmp (no server)
make dev      # installs gems if `bundle check` fails, then starts Puma via bin/dev
```

Manual equivalent (no Make):

```bash
bin/setup --skip-server
bin/dev
```

One-shot:

```bash
bundle install
bin/rails db:prepare
bin/dev
```

If gems are broken after a **Ruby upgrade** (load errors, missing native extensions), reinstall:

```bash
make reinstall   # bundle install --redownload
# or: bundle install --redownload
# or: rm -rf vendor/bundle .bundle/config && bundle install
```

Configure **Action Mailer** for development (e.g. Letter Opener or Mailcatcher) and **SMTP** (or provider) for production; document env vars here once finalized.

---

## Testing

```bash
bin/rails test
# or
bin/rspec
```

(Update the command to match the test stack chosen during implementation.)

---

## Deployment (outline)

- Run **Puma** (or similar) behind a reverse proxy (e.g. **Caddy** or nginx) with TLS.
- Set `RAILS_ENV=production`, secrets via **credentials** or environment, secure session cookie flags.
- Run `bin/rails db:migrate` on deploy; precompile assets if the app serves them from the pipeline.

A more detailed production example (systemd + Caddy) is sketched in [`primer.md`](primer.md).

---

## Documentation map

| File        | Purpose                                      |
|------------|-----------------------------------------------|
| [`prd.md`](prd.md) | Requirements, data model, acceptance checklist, **flow & sequence diagrams** for auth, PDF, email |
| [`primer.md`](primer.md) | Rails concepts, DB/Redis/Caddy notes (study aid) |

---

## License

Specify license when the project is published.
