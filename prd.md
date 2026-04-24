# PRD: ror-store (basic CRM)

## Summary

A small **Ruby on Rails** full-stack app for learning and practice: manage **products**, **customers**, **orders** (with **line items**), and **user accounts** protected by **cookie-based sessions**. Each order has **invoice** and **payment** status on the same record. The app can **generate a PDF** for an order and **email** that PDF to a recipient.

**Non-goals (initial scope):** multi-tenancy, payments gateway integration, separate invoicing/AR modules, mobile apps, complex RBAC (beyond “must be logged in”).

---

## Flow: authenticated staff journey (high level)

Staff use the app almost entirely behind a login. Unauthenticated visitors only hit sign-in (and optional health check).

```mermaid
flowchart TD
    Start([Visitor]) --> SignIn{Valid session?}
    SignIn -->|No| LoginPage[Login page]
    LoginPage --> Auth[Submit credentials]
    Auth --> SessionOk{Session created?}
    SessionOk -->|No| LoginPage
    SessionOk -->|Yes| App[Authenticated app]
    SignIn -->|Yes| App
    App --> Catalog[Products CRUD]
    App --> People[Customers CRUD]
    App --> Orders[Orders + line items CRUD]
    Orders --> Pdf[Generate / download PDF]
    Orders --> Mail[Email PDF to recipient]
    App --> Logout[Logout]
    Logout --> LoginPage
```

---

## Sequence: sign-in and protected page

```mermaid
sequenceDiagram
    participant U as Browser
    participant R as Rails router
    participant C as SessionsController
    participant M as User / session store
    participant P as Protected controller

    U->>R: GET /login
    R->>C: new
    C-->>U: 200 login form

    U->>R: POST /session (email, password)
    R->>C: create
    C->>M: authenticate user
    alt invalid credentials
        M-->>C: nil / false
        C-->>U: 422 / redirect + flash
    else valid
        M-->>C: user
        C->>M: establish session (cookie)
        C-->>U: 302 redirect to app root
    end

    U->>R: GET /orders (with session cookie)
    R->>P: index
    P->>M: verify session / current_user
    alt not logged in
        P-->>U: 302 to /login
    else logged in
        P-->>U: 200 orders index
    end
```

---

## Sequence: order PDF download

```mermaid
sequenceDiagram
    participant U as Browser
    participant R as Rails router
    participant O as OrdersController
    participant Li as LineItem / Order
    participant Pdf as PDF generator

    U->>R: GET /orders/:id.pdf (or POST generate)
    R->>O: show / download_pdf
    O->>Li: load order + line items + customer
    Li-->>O: order graph
    O->>Pdf: render document (Prawn / etc.)
    Pdf-->>O: PDF bytes
    O-->>U: Content-Disposition attachment
```

---

## Sequence: email order PDF (Action Mailer)

```mermaid
sequenceDiagram
    participant U as Browser
    participant R as Rails router
    participant O as OrdersController
    participant M as OrderMailer
    participant Job as Active Job (optional)
    participant S as SMTP / provider
    participant Pdf as PDF generator

    U->>R: POST /orders/:id/send_invoice
    R->>O: send_invoice
    O->>Pdf: build PDF for order
    Pdf-->>O: PDF bytes or tempfile path
    O->>M: order_invoice_email(order, recipient, pdf)
    alt sync delivery
        M->>S: deliver_now
    else async (if configured)
        M->>Job: perform_later
        Job->>S: deliver
    end
    S-->>U: (async) message accepted
    O-->>U: redirect + flash
```

---

## Flow: order domain (conceptual)

Invoice and payment status live on `orders`; line items reference products with price snapshots.

```mermaid
flowchart LR
    subgraph auth [Access]
        User[User]
        Session[Session]
        User --- Session
    end
    Customer[Customer]
    Order[Order]
    LineItem[LineItem]
    Product[Product]

    Customer -->|has many| Order
    Order -->|has many| LineItem
    Product -->|has many| LineItem
    Order -->|invoice status + payment status| Order
```

---

## Personas

- **Internal user:** staff member who logs in, maintains catalog and customers, creates/updates orders, exports PDF, sends email.

---

## Data model (conceptual)

### User

- Identifies a person who can use the app.
- Fields (illustrative): `email` (unique), `password_digest` (has_secure_password) or dev-approved equivalent, timestamps.
- **No** public registration required for v1 unless specified later; can seed a user or add sign-up in a follow-up.

### UserSession (or Session store)

- **Cookie-based auth:** server-side session or signed cookie strategy consistent with “user_sessions” naming.
- Requirements:
  - Logging in creates a session bound to a user.
  - Logging out destroys it.
  - **All app pages and actions** (except login/logout and possibly a health check) require a **valid session**; unauthenticated users are redirected to sign-in.

*Implementation note for build phase:* use `user_sessions` as a resource (e.g. `UserSession` model with token/digest, or `SessionsController` with Rails `session` cookie)—pick one clear approach and document it in the README.

### Product

- Sellable item: at minimum `name`, `sku` (optional unique), `unit_price`, `active` (boolean), timestamps.

### Customer

- `name`, `email`, `phone` (optional), `notes` (optional), timestamps.

### Order

- Belongs to **customer** (required).
- **Status fields on the same model** (no separate invoice/payment modules):
  - **Invoice status** — e.g. enum: `draft`, `sent`, `void` (or similar; finalize in implementation).
  - **Payment status** — e.g. enum: `unpaid`, `partial`, `paid` (or similar).
- Other fields: `order_number` (unique, human-readable), `placed_at` or `ordered_at`, optional `notes`, timestamps.
- **Totals:** store `subtotal` / `tax` / `total` as needed, or derive from line items; PDF should reflect final figures consistently.

### LineItem

- Belongs to **order** and **product**.
- `quantity` (decimal if needed, else integer), `unit_price_snapshot` (price at time of order), `line_total` (derived or stored), timestamps.
- Price snapshot avoids catalog changes breaking historical orders.

### Associations

- `Customer` has_many `orders`.
- `Order` has_many `line_items`, belongs_to `customer`.
- `LineItem` belongs_to `order`, belongs_to `product`.
- `Product` has_many `line_items` (optional `has_many :orders, through: :line_items` for reporting).

---

## Functional requirements

### Auth & access control

- **Users** table; **user_sessions**-aligned session flow (see above).
- **Every page** requires a logged-in user except the **login** flow (and **logout**). Redirect unauthenticated users to sign-in; optionally flash a message.
- Password reset: **out of scope** for v1 unless time permits (call out in README as backlog).

### CRUD

- Full CRUD for **products**, **customers**, **orders** (order header), **line items** (nested under order or dedicated nested routes—choose one pattern and stick to it).
- List/index pages with simple filters (e.g. order by date, filter by status) are nice-to-have, not mandatory for v1.

### Order PDF

- **Generate a PDF** document for a single order: header (order number, dates, customer), line items table, subtotal/total, invoice and payment status labels.
- Use a **maintained** Ruby PDF approach (e.g. Prawn, or wkhtmltopdf-based if preferred—decide in implementation; document in README).
- **Download** in browser and/or **attach to email** (both required: see email section).

### Email

- Send an email that **includes the order PDF** as an attachment (or a link if attachment is deferred—**preference: attachment**).
- Use **Action Mailer**; configuration for **development** (e.g. letter_opener or mailcatcher) and **production** (SMTP or provider) described in README.
- “Send to” address: default to **customer email** with optional override on send action (if quick to add); otherwise v1 can always use customer email.

### UI / stack expectations

- **Server-rendered** Rails with **Hotwire**-friendly forms (Turbo optional but recommended for modern Rails).
- Keep styling simple (e.g. basic CSS or a light framework) unless a design system is introduced later.

---

## Non-functional

- **Rails & Ruby:** current supported Rails 7/8 and Ruby per `.ruby-version` in repo (set during implementation).
- **Database:** PostgreSQL recommended for production; SQLite acceptable for local dev if documented.
- **Security:** strong parameters, CSRF on forms, secure session settings in production, no credentials in git (use `credentials` or env).

---

## Acceptance checklist (v1)

- [ ] Log in / log out; session required for all non-auth routes.
- [ ] CRUD: products, customers, orders, line items.
- [ ] Order has **invoice status** and **payment status** on `orders` table.
- [ ] Order PDF generated with correct data.
- [ ] Email sends with PDF attached to intended recipient.
- [ ] README documents setup, env vars, and how to run mail/PDF in dev.

---

## Open decisions (to resolve when building)

- Exact enums/strings for invoice and payment status.
- Whether `User` sign-up is admin-only, seeded, or public.
- Session implementation detail: `UserSession` model vs Rails `session` + `sessions` controller only.

---

## Future ideas (backlog)

- Role-based permissions (admin vs read-only).
- Order search, pagination, exports (CSV).
- Webhooks or payment provider integration.
