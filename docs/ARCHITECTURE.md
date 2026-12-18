# System Architecture Specification

- **Project Name**: `Kivo.KasirPos`
- **Status**: `DRAFT` (Phase 1 Documentation Gate — Pending User Sign-off)
- **Owner**: `AgentsV2 Architect`
- **Last Updated**: `2026-11-27`

## 1. Technology Stack & Runtime

- **Mobile / POS Client (`KivoApp/`)**:
  - **Language / SDK**: Dart `^3.12.2` / Flutter
  - **Local Persistence**: `sqflite` (`^2.4.3`), `sqflite_common_ffi` (`^2.4.2+1`) for desktop/test, `flutter_secure_storage` (`^10.0.0`) for tokens/PINs
  - **Networking (Pro Lite / Pro only)**: `http` (`^1.6.0`), `web_socket_channel` (`^3.0.3`), `connectivity_plus` (`^7.3.1`)
- **Backend Server (`KivoServer/`)**:
  - **Language / Runtime**: Go `1.26.0`
  - **Database**: MySQL `8.4` (`go-sql-driver/mysql`, `golang-migrate/migrate/v4`)
  - **External Services (Pro tier)**: GOWA (WhatsApp HTTP API), Hermes AI Agent, Midtrans Sandbox/Production, Google OIDC (`go-oidc/v3`)

## 2. Directory Structure & Module Boundaries

```text
Kivo.KasirPos/
├── design/                 # Brand assets (kivo_icon.png, kivo_wordmark.png, design_reference.jpg) & prototype
├── docs/                   # Canonical AgentsV2 docs (PRD.md, ARCHITECTURE.md, TASKS.md) & domain specs
├── KivoApp/                # Flutter POS / OMS / KDS client
│   ├── assets/images/      # Kivo logos & product assets
│   ├── lib/
│   │   ├── auth/           # Session, optional late-login, PIN/password lock (pro_lite+)
│   │   ├── bootstrap/      # App startup & plan-aware routing (skip auth in free)
│   │   ├── cart/           # Sticky cart state & item modifiers
│   │   ├── core/           # PlanTier, FeatureGate, config, formatters
│   │   ├── dashboard/      # Beranda KPI card, quick actions, recent activity
│   │   ├── data/           # SQLite schema, DAOs, outbox sync (gated by plan)
│   │   ├── finance/        # Financial recap & 7-day sales report
│   │   ├── menu/           # Product & stock management (with optional variants/toppings)
│   │   ├── pos/            # Kasir grid, search, cash & static QRIS checkout
│   │   ├── settings/       # Outlet settings, plan status, locked Pro/Pro Lite badges
│   │   ├── theme/          # Kivo Electric Blue (#0B5CFF) & Brand Navy (#051336) ThemeData
│   │   └── kds/, queue/    # Pro-tier KDS & multi-channel order queue
│   └── test/               # Unit & widget tests
└── KivoServer/             # Golang backend (used by pro_lite sync/backup & pro multi-channel)
    ├── cmd/
    ├── internal/
    └── migrations/
```

### Layer & Plan Dependency Rules
1. **Plan Entitlement Boundary (`core/plan`)**:
   - `PlanTier` enum: `free`, `proLite`, `pro`, `proMax`.
   - `FeatureGate` service determines feature availability (`localPos`, `localProducts`, `localReports`, `kdsMode` are unlocked in `PlanTier.free`, with `kdsMode` controlled by an optional `enable_kds_mode` toggle; `cloudSync`, `backupRestore`, `pinPasswordLock` require `proLite`; `waBot`, `webCustomerOrder`, `midtransAuto` require `pro`).
   - In `PlanTier.free`, `SyncEngine`, `WebSocketClient`, `GowaService`, and `AuthGuard` are **never initialized**; all reads/writes go exclusively to local SQLite, and legacy `ProfileSheet` dummy data is hidden.
2. **UI & Presentation**:
   - Follows `Design.md` and `design/assets/design_reference.jpg`.
   - Top app bar displays the **Kivo** wordmark, active plan badge (`Free`), and a compact pulsing green (online/syncing) or grey (offline) connectivity dot.
   - Locked features remain visible in navigation/settings with a lock/tier badge (`Pro Lite` / `Pro`) and trigger an upgrade/plan comparison sheet when tapped.
   - **Login Portal** in Settings is rendered as a UI-only preview bottom sheet in `free` mode (real auth wired in `TASK-008`).

## 3. Data Models & Schemas

### Local SQLite Schema (`KivoApp`, Offline-First Core)
- **`app_settings`**: `key TEXT PRIMARY KEY`, `value TEXT` — stores `plan_tier` (default `free`), `outlet_name` (default `Toko Kita`), `enable_stock_tracking` (default `true`), `enable_variants_toppings` (default `false`), `buffet_prasmanan_enabled` (default `false`), `enable_kds_mode` (default `false`), `sales_channels_json` (default WhatsApp, ShopeeFood, GoFood, GrabFood, Web Order with `isActive` & optional `defaultMarkupPct`), `pin_hash` (nullable, `pro_lite+`).
- **`categories`**: `id TEXT PRIMARY KEY`, `name TEXT`, `sort_order INTEGER`, `is_active INTEGER` — seeded with default categories (`Umum`, `Makanan`, `Minuman`, `Snack`, `Jasa`) and supports user-created, edited, and toggled On/Off categories locally in SQLite.
- **`products`** (evolved from `menu_items`): `id`, `name`, `category`, `price_idr`, `hpp_amount`, `channel_prices_json`, `stock_qty` (nullable/integer), `image_path`, `is_available`, `has_variants`, `updated_at`, `sync_status`.
- **`toppings`** (dedicated Prasmanan topping table, DB v16): `id TEXT PRIMARY KEY`, `code TEXT`, `name TEXT`, `category TEXT`, `price_idr INTEGER`, `stock_qty INTEGER`, `unit TEXT`, `is_active INTEGER`, `updated_at TEXT`. Used exclusively for **Topping Prasmanan** management and the POS **Prasmanan** builder flow (with automatic stock decrement on checkout).
- **`transactions` / `orders`**: `id`, `local_order_no`, `source` (`kasir` in `free`; `web`/`whatsapp` in `pro`), `payment_method` (`cash`, `static_qris`, `manual_transfer`, `midtrans`), `payment_status`, `order_status` (`COMPLETED` when KDS is off; `PENDING` -> `IN_PROGRESS` -> `READY` -> `COMPLETED` when KDS is on), `kds_enabled` (`INTEGER` `0`/`1`), `subtotal_idr`, `discount_idr`, `total_idr`, `paid_idr`, `change_idr`, `created_at`, `sync_status`.
- **`transaction_items`**: `id`, `transaction_id`, `product_id`, `product_name`, `qty`, `unit_price_idr`, `modifiers_json`, `notes`.
- **`cash_flows`** (for financial recap): `id`, `type` (`income` | `expense`), `category`, `amount_idr`, `note`, `reference_id`, `created_at`.

### Migration Strategy (`free` -> `pro_lite` / `pro`)
- Every local record uses a client-generated UUID (`id`) and `sync_status` (`local_only` | `pending_sync` | `synced`).
- When a `free` user upgrades to `pro_lite` and completes optional late login, existing `local_only` records are marked `pending_sync` and pushed idempotently to `KivoServer`.

## 4. API / Interface Contracts

- **Free Tier**: Zero remote HTTP/WS calls. All operations execute against local SQLite repositories.
- **Pro Lite Tier (`KivoServer` endpoints)**:
  - `POST /api/v1/auth/login` & `POST /api/v1/auth/register` (optional late login).
  - `POST /api/v1/sync/push` & `GET /api/v1/sync/pull` (products, stock, transactions, cash flows).
  - `POST /api/v1/backup/export` & `POST /api/v1/backup/restore`.
- **Pro Tier (`KivoServer` endpoints)**:
  - Existing GOWA webhook, Hermes AI order extraction, Web Customer Ordering, Midtrans webhook, and `/ws/orders` WebSocket stream.

## 5. Security & Error-Handling Strategy

- **`free` Mode**: No network attack surface; local data stays on device.
- **`pro_lite` PIN/Password Lock**: Stored as salted hash in `flutter_secure_storage`; never logged or transmitted in plaintext.
- **`pro_lite` / `pro` Cloud Auth**: Bearer/session tokens stored in `flutter_secure_storage`; `.env` secrets excluded from Git.
- **Error Envelope**: Standardized Indonesian user-facing messages with icon + text (never color alone).

## 6. Testing & Verification Strategy

- **Flutter Static Analysis**: `cd KivoApp && flutter analyze`
- **Flutter Unit & Widget Tests**: `cd KivoApp && flutter test`
- **Backend Go Tests**: `cd KivoServer && go test ./...`
- **Backend Check**: `cd KivoServer && ./run.sh check`

## 7. Architecture Decision Records (ADRs)

- **ADR-001**: **Local-First `free` Tier with Zero Login** — Removes onboarding friction for UMKM/small merchants; SQLite is the single source of truth in `free` mode, while UUIDs + `sync_status` enable seamless later migration to `pro_lite`.
- **ADR-002**: **Visible Locked Features with Tier Badges** — Displaying `Pro Lite` / `Pro` badges on locked settings/features communicates upgrade value without blocking core offline POS workflows.
- **ADR-003**: **Kivo Electric Blue Design System** — Replaces legacy cocoa-brown Martabak branding with a general, high-trust POS palette (`#0B5CFF` / `#051336` / `#F6F8FC`) adaptable to retail, cafe, and F&B outlets.
- **ADR-004**: **Flexible Prasmanan Options & Interactive Product Tour** — Broth and spicy-level options in `BuffetBuilderSheet` are driven by `app_settings` (`buffet_broth_enabled`, `buffet_broth_options`, `buffet_spicy_enabled`) rather than hardcoded strings, and first-time `AppShell` entry presents a spotlight coach-mark walkthrough (`ProductTourOverlay`) tracked via `product_tour_completed`.
