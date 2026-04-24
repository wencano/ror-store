# Ruby on Rails: A Job-Interview Primer

A concise guide for developers new to Rails who need to speak credibly in interviews and know where to start building full-stack apps.

---

## 1. What Rails Is (One Paragraph)

**Ruby on Rails** is a **full-stack web framework** written in **Ruby**. It ships with tools for HTTP routing, HTML rendering, database access (via **Active Record**), background jobs, WebSockets, and an asset pipeline. Rails favors **convention over configuration**: if you name files and folders the “Rails way,” the framework wires a lot together automatically—less boilerplate than many stacks, but you must learn the conventions.

---

## 2. Short History

| Year | Milestone |
|------|-----------|
| 2004 | **David Heinemeier Hansson** extracts Rails from **Basecamp**; open-sourced. |
| 2005 | Rails 1.0; popularizes **MVC**, **Active Record**, **RESTful** routing in Ruby. |
| 2007–2010 | “Web 2.0” era; many startups adopt Rails for speed of development. |
| 2013 | Rails 4; strong params, Russian Doll caching, etc. |
| 2019 | Rails 6; **Webpacker** (later evolving toward JS bundling choices), **Action Mailbox / Text**. |
| 2021+ | Rails 7; **Hotwire** (Turbo + Stimulus) as default path for reactive UI without heavy SPA frameworks. |
| Ongoing | Mature ecosystem: **Sidekiq**, **Devise**, **RSpec**, **RuboCop**, **Solid Queue** (Rails 8+), etc. |

**Interview sound bite:** Rails optimizes for **developer happiness** and **speed to MVP**, with opinions on structure so teams stay consistent.

---

## 3. Mental Model: Request → Response

```mermaid
sequenceDiagram
    participant Browser
    participant Caddy
    participant Puma
    participant Router
    participant Controller
    participant Model
    participant DB

    Browser->>Caddy: HTTPS request
    Caddy->>Puma: Reverse proxy (HTTP)
    Puma->>Router: Rack app
    Router->>Controller: dispatch action
    Controller->>Model: query / persist
    Model->>DB: SQL
    DB-->>Model: rows
    Model-->>Controller: objects
    Controller-->>Router: render / redirect
    Router-->>Puma: HTML/JSON
    Puma-->>Caddy: response
    Caddy-->>Browser: HTTPS response
```

**Typical stack in production:** **Puma** (app server) behind **nginx** or **Caddy** (TLS + static files), optional **Redis** (cache, sessions, job queues), **PostgreSQL** or **MySQL**.

---

## 4. MVC + Where Things Live

```mermaid
flowchart LR
    subgraph client [Client]
        V[Browser]
    end
    subgraph rails [Rails app]
        R[Router config/routes.rb]
        C[Controller app/controllers]
        M[Model app/models]
        VW[View app/views]
    end
    subgraph data [Persistence]
        DB[(Database)]
    end
    V -->|HTTP| R
    R --> C
    C --> M
    C --> VW
    M --> DB
```

| Piece | Role |
|--------|------|
| **Model** | Domain logic + DB mapping (Active Record). |
| **View** | Templates (ERB by default), partials, layouts. |
| **Controller** | Parses request, calls models, picks status/view or JSON. |
| **Routes** | Maps URLs + HTTP verbs to controller **actions**. |

---

## 5. System Requirements (Typical Dev Machine)

Rough guidelines (adjust per Rails version—check the release notes for your target version):

- **Ruby:** 3.1+ common for Rails 7.x; Rails 8 may expect newer Ruby—use **rbenv**, **asdf**, or **chruby** to install exact versions.
- **Bundler:** `gem install bundler` (dependency manager for Ruby gems).
- **Node + Yarn** (or importmaps only): Rails 7+ often uses **importmap** or **jsbundling/cssbundling**; some apps still use **esbuild**/**webpack**—the `Gemfile` and `package.json` tell you which.
- **Database client libs:** PostgreSQL (`libpq`) or MySQL client libraries for native extensions.
- **Redis:** Optional locally unless you use Action Cable scaling, cache store, or Sidekiq.

**Create a new app:**

```bash
gem install rails
rails new myapp --database=postgresql   # or mysql, sqlite3
cd myapp && bin/setup
bin/rails server
# http://localhost:3000
```

---

## 6. Syntax & Conventions (Minimal Cheat Sheet)

### 6.1 Routes (`config/routes.rb`)

```ruby
Rails.application.routes.draw do
  root "posts#index"
  resources :posts
  # REST: index, show, new, create, edit, update, destroy
end
```

`resources :posts` implies URLs like `GET /posts`, `POST /posts`, `GET /posts/:id`, etc.

### 6.2 Controller

```ruby
class PostsController < ApplicationController
  before_action :set_post, only: %i[show edit update destroy]

  def index
    @posts = Post.order(created_at: :desc)
  end

  def show; end

  def create
    @post = Post.new(post_params)
    if @post.save
      redirect_to @post, notice: "Created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def set_post
    @post = Post.find(params[:id])
  end

  def post_params
    params.require(:post).permit(:title, :body)
  end
end
```

**Strong parameters:** `permit` lists allowed fields—mass assignment protection.

### 6.3 Model (Active Record)

```ruby
class Post < ApplicationRecord
  validates :title, presence: true, length: { maximum: 200 }
  has_many :comments, dependent: :destroy
end
```

### 6.4 Migration

```ruby
class CreatePosts < ActiveRecord::Migration[7.1]
  def change
    create_table :posts do |t|
      t.string :title, null: false
      t.text :body
      t.timestamps
    end
    add_index :posts, :title
  end
end
```

Run: `bin/rails db:migrate`

### 6.5 View (ERB snippet)

```erb
<h1>Posts</h1>
<ul>
  <% @posts.each do |post| %>
    <li><%= link_to post.title, post %></li>
  <% end %>
</ul>
```

### 6.6 Console & generators

```bash
bin/rails console      # REPL with app loaded
bin/rails generate model Comment post:references body:text
bin/rails db:migrate
```

---

## 7. Connecting PostgreSQL

**Gemfile:**

```ruby
gem "pg"
```

**`config/database.yml`** (example):

```yaml
default: &default
  adapter: postgresql
  encoding: unicode
  pool: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>
  username: <%= ENV["DB_USERNAME"] %>
  password: <%= ENV["DB_PASSWORD"] %>
  host: <%= ENV.fetch("DB_HOST", "localhost") %>

development:
  <<: *default
  database: myapp_development

production:
  <<: *default
  database: myapp_production
```

**Create DB:** `bin/rails db:create`

**Interview tip:** Active Record migrations are versioned; **schema.rb** (or `structure.sql`) is the canonical snapshot of the DB shape.

---

## 8. Connecting MySQL

**Gemfile:**

```ruby
gem "mysql2"
```

**`config/database.yml`** (example):

```yaml
default: &default
  adapter: mysql2
  encoding: utf8mb4
  pool: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>
  username: <%= ENV["DB_USERNAME"] %>
  password: <%= ENV["DB_PASSWORD"] %>
  host: <%= ENV.fetch("DB_HOST", "127.0.0.1") %>

development:
  <<: *default
  database: myapp_development

production:
  <<: *default
  database: myapp_production
```

Ensure MySQL uses **`utf8mb4`** for full Unicode. Run `bin/rails db:create`.

---

## 9. Connecting Redis

Rails uses Redis for several **optional** concerns:

| Use case | Typical setup |
|----------|----------------|
| **Cache store** | `config.cache_store = :redis_cache_store, { url: ENV["REDIS_URL"] }` |
| **Session store** | `redis-session-store` gem or Rails built-ins depending on version |
| **Action Cable** adapter | `adapter: redis` in `config/cable.yml` for multi-server |
| **Sidekiq** | `Sidekiq.configure_server { |c| c.redis = { url: ENV["REDIS_URL"] } }` |

**Gemfile (example for cache + cable):**

```ruby
gem "redis"
```

**`config/cable.yml`** (production excerpt):

```yaml
production:
  adapter: redis
  url: <%= ENV.fetch("REDIS_URL") { "redis://localhost:6379/1" } %>
  channel_prefix: myapp_production
```

**Environment:**

```bash
export REDIS_URL=redis://:password@127.0.0.1:6379/0
```

---

## 10. Deploying on a Linux VM with Caddy

High-level pattern: **Caddy** terminates TLS and reverse-proxies to **Puma** (Unix socket or loopback TCP). **Systemd** keeps Puma alive.

```mermaid
flowchart TB
    Internet[Internet]
    Caddy[Caddy :443 TLS]
    Puma[Puma :3000 or unix socket]
    App[Rails app]
    Internet --> Caddy
    Caddy --> Puma
    Puma --> App
```

### 10.1 Server prep

```bash
# Example: Ubuntu — install Ruby (rbenv), Node if needed, build tools, DB, Redis
sudo apt update && sudo apt install -y build-essential libssl-dev libyaml-dev \
  libreadline-dev zlib1g-dev libpq-dev redis-server
# Install Caddy: https://caddyserver.com/docs/install
```

Deploy code (git clone), `bundle config set deployment true`, `bundle install`, `RAILS_ENV=production bin/rails assets:precompile`, `bin/rails db:migrate`.

### 10.2 Puma bind (TCP or socket)

In **`config/puma.rb`** (common production pattern), bind to a Unix socket:

```ruby
bind "unix:///var/www/myapp/shared/tmp/sockets/puma.sock"
```

Or use `0.0.0.0:3000` and proxy to `127.0.0.1:3000`.

### 10.3 Systemd unit (`/etc/systemd/system/myapp.service`)

```ini
[Unit]
Description=Myapp Puma
After=network.target

[Service]
Type=simple
User=deploy
WorkingDirectory=/var/www/myapp/current
Environment=RAILS_ENV=production
Environment=REDIS_URL=redis://127.0.0.1:6379/0
EnvironmentFile=/var/www/myapp/shared/.env
ExecStart=/home/deploy/.rbenv/shims/bundle exec puma -C config/puma.rb
Restart=always

[Install]
WantedBy=multi-user.target
```

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now myapp
```

### 10.4 Caddyfile

**Reverse proxy to Unix socket:**

```caddy
myapp.example.com {
    encode gzip
    reverse_proxy unix//var/www/myapp/shared/tmp/sockets/puma.sock
}
```

**Or TCP:**

```caddy
myapp.example.com {
    encode gzip
    reverse_proxy 127.0.0.1:3000
}
```

Reload Caddy: `sudo systemctl reload caddy`

**Static files / `public`:** For simplest setups, Rails + Puma serves assets; for heavy traffic, some teams use Caddy `file_server` for `/assets` or a CDN—optional optimization.

**Secrets:** Use real secrets via environment (`RAILS_MASTER_KEY` + `config/credentials.yml.enc`, or a vault). Never commit production passwords.

---

## 11. Rails best practices (practical)

These are widely repeated norms in production Rails codebases—good interview fodder and good defaults when you build.

| Area | Practice |
|------|-----------|
| **Controllers** | Keep them **thin**: parse params, call a service/query object, set flash/redirect or render. Avoid multi-step business rules inline. |
| **Models** | Validations, associations, scopes, and **small** domain behavior belong here. If a class grows huge, extract **service objects** or **concerns** (with care). |
| **Mass assignment** | Always use **strong parameters** (`permit`); never pass raw `params` into `Model.new` in production code. |
| **SQL** | Watch **N+1** (`bullet` gem in dev helps). Use `includes` / `preload` / `eager_load` deliberately. Add **DB indexes** for foreign keys and frequent filters. |
| **Transactions** | Wrap multi-step writes in `ApplicationRecord.transaction` so failures roll back together. |
| **Jobs** | **Idempotent** where possible; set **timeouts** and retries for external APIs (LLMs, payment providers). **Never** run long LLM calls on the web thread in production—use **Active Job** (or Sidekiq). |
| **Secrets** | API keys in **credentials** or env vars—not in git. Rotate keys you accidentally committed. |
| **Autoloading** | **Zeitwerk** maps file paths to constants (`app/models/user.rb` → `User`). In modern Rails, **subfolders of `app/`** (except `assets`, `javascript`, `views`) are autoloaded—so `app/services` and `app/agents` work without extra config. Use `config.autoload_paths` for paths outside `app/` (e.g. some `lib/` layouts). |
| **Style / quality** | **RuboCop** (often with `rubocop-rails`) and a **CI** check. **Tests**: Minitest (default) or **RSpec**; add a few **system** or **request** specs for critical flows. |
| **APIs** | For JSON, use consistent **status codes**, **pagination** meta, and **schema documentation** (e.g. rswag, or hand-maintained OpenAPI) if the API is public or cross-team. |

**Anti-patterns to avoid saying you love in interviews:** giant **god models**, business logic in **ERB**, unscoped `Model.all` in hot paths, **blocking** external I/O in controllers at scale.

---

## 12. AI agents / LLM services in Rails (vs FastAPI + `agents/`)

If you are used to **FastAPI** with an **`agents/`** directory, the same *ideas* apply: **orchestration** (tool calls, prompts, state) lives in plain Ruby classes; **HTTP** is still Rails routes + controllers (or a single API controller namespace).

### 12.1 Mental map: Python vs Ruby

| Concern | Typical FastAPI (Python) | Typical Rails (Ruby) |
|--------|---------------------------|----------------------|
| **HTTP entry** | `APIRouter`, `@app.post(...)` | `config/routes.rb` → `*Controller#action` |
| **Request body / validation** | Pydantic models | Strong params + validations on Active Record, or **dry-validation** / **dry-schema**, or a **form object** |
| **“Agent” orchestration** | Classes/functions under `agents/` | **POROs** (plain Ruby) under `app/services/` or `app/agents/` |
| **Async / background** | `asyncio`, `BackgroundTasks`, Celery/RQ | **Active Job** (`perform_later`); **Sidekiq** + Redis in production |
| **Dependency injection** | `Depends()` | Mostly **explicit constructors** (`new(agent: MyAgent.new)`); **dry-system** if you want a container |
| **HTTP client to OpenAI/etc.** | `httpx`, official SDKs | **Faraday**, **Net::HTTP**, or gems like **`ruby-openai`** |
| **Streaming responses** | FastAPI `StreamingResponse` | Rack **streaming**, **SSE**, or Action Cable—more wiring than FastAPI for raw streams |

Rails does not ship an “agent framework.” You **compose** gems + Ruby code the way you compose FastAPI + your own `agents/` package.

### 12.2 Where to put agent code (like `agents/`)

Rails (Zeitwerk) **autoloads every subdirectory of `app/`** at boot **except** `assets`, `javascript`, and `views`. So you can add **`app/services`** and **`app/agents`** and start dropping Ruby files there—no `autoload_paths` tweak needed on current Rails. (For code under `lib/`, or unusual paths, add `config.autoload_paths` in `config/application.rb`.)

Two common layouts:

**A. `app/services`** — popular name for non-HTTP orchestration (agents, workflows, integrations).

Use **Zeitwerk-friendly** names: e.g. `app/services/invoice_agent.rb` defining `Services::InvoiceAgent`, or a single-class file whose path matches the constant (teams differ—stay consistent).

**B. `app/agents` (familiar if you come from `agents/`)**  

Example layout:

```text
app/agents/
  support_agent.rb      # e.g. module Agents; class SupportAgent
  tools/
    lookup_order.rb
```

Define `Agents::SupportAgent` in `app/agents/support_agent.rb`; nested folders become nested constants (e.g. `app/agents/tools/lookup_order.rb` → `Agents::Tools::LookupOrder`).

### 12.3 Flow: synchronous API call (compare to FastAPI)

```mermaid
sequenceDiagram
    participant C as Client
    participant R as Rails router
    participant Ct as Api::ChatController
    participant A as Agents::ChatAgent
    participant L as LLM HTTP API

    C->>R: POST /api/v1/chat
    R->>Ct: create
    Ct->>A: run(messages: ...)
    A->>L: POST completions (Faraday / SDK)
    L-->>A: completion
    A-->>Ct: result object / string
    Ct-->>C: 200 JSON
```

**FastAPI parallel:** router handler → `agents/chat.py` function → `httpx` / SDK → return Pydantic response model.

### 12.4 Flow: async job (recommended for slow LLM calls)

```mermaid
sequenceDiagram
    participant C as Client
    participant Ct as ChatController
    participant J as ChatJob (Active Job)
    participant A as ChatAgent
    participant L as LLM API
    participant DB as Database

    C->>Ct: POST /api/v1/chat (enqueue)
    Ct->>J: perform_later(...)
    Ct-->>C: 202 Accepted + job id (optional)
    J->>A: run(...)
    A->>L: long request
    L-->>A: completion
    A->>DB: save message / result
```

This matches the Python pattern of returning quickly and processing in **Celery/RQ**, except Rails’ first-class abstraction is **Active Job** (adapter: Sidekiq, Solid Queue, etc.).

### 12.5 Minimal Ruby service sketch (conceptual)

```ruby
# app/agents/support_agent.rb
module Agents
  class SupportAgent
    def initialize(client: default_client)
      @client = client
    end

    def answer(question:, context: {})
      @client.complete(
        system: "You are a support bot...",
        user: question,
        # tool / function calling would be extra Ruby wrapping your provider
      )
    end

    private

    def default_client
      # e.g. wrap ENV["OPENAI_API_KEY"] + Faraday
      LlmClient.new
    end
  end
end
```

Controller stays thin:

```ruby
class Api::ChatController < ApplicationController
  def create
    result = Agents::SupportAgent.new.answer(question: params.require(:question))
    render json: { answer: result }
  end
end
```

For **tool use** / multi-step agents, Ruby has no single standard library like LangChain in Python; teams often use **small custom classes** per tool, or a Ruby gem if one fits (ecosystem moves fast—check current options for your provider).

### 12.6 When to keep AI in Python anyway

Some teams run **FastAPI** (or a thin worker) for **ML-heavy** or **GPU** workloads and call it from Rails over HTTP—**polyglot** is fine. Rails still excels at **accounts, billing UI, admin, email, CRUD**, while Python services handle **inference** if that’s where your team’s strength and libs are.

---

## 13. “Full Stack” in Rails Today

- **Server-rendered HTML** + **Hotwire (Turbo + Stimulus)** is the default Rails 7+ path: fast forms, partial updates, less JS than a SPA.
- **API-only mode:** `rails new myapi --api` — JSON for React/Vue/mobile; still use Active Record, jobs, etc.
- **Background work:** **Active Job** abstracts adapters; **Sidekiq** is very common in production with Redis.

---

## 14. Topics Often Mentioned in Rails Interviews

- **REST** and `resources` routing  
- **N+1 queries** and `includes` / `preload` / `eager_load`  
- **Transactions** (`ApplicationRecord.transaction`)  
- **CSRF** protection (`authenticity_token` in forms)  
- **Migrations** vs **schema**  
- **Credentials** (`bin/rails credentials:edit`)  
- **RSpec vs Minitest**  
- **RuboCop** and Ruby style  

---

## 15. Further Reading (Official)

- [Ruby on Rails Guides](https://guides.rubyonrails.org/)  
- [API documentation](https://api.rubyonrails.org/)  
- [Caddy documentation](https://caddyserver.com/docs/)  

---

*This file is a study aid, not a substitute for running through a tutorial app end-to-end. Building a small CRUD app locally is the fastest way to make the conventions stick.*
