# Product Requirements Document (PRD)

- **Project Name**: `Kivo.KasirPos`
- **Status**: `DRAFT` (Phase 1 Documentation Gate — Pending User Sign-off)
- **Owner**: `AgentsV2 PM`
- **Last Updated**: `2026-11-27`

## 1. Problem Statement & Goals

- **Problem**: Small and medium businesses (UMKM, warung, cafes, retail shops, and F&B outlets) need a fast, dependable Point-of-Sale (POS) and financial recap app that works immediately without mandatory account creation or internet dependency, while offering a clear upgrade path to cloud sync, PIN/password security, WhatsApp order automation, Web ordering, and Kitchen Display System (KDS) as the business grows.
- **Target Users**:
  - **Solo / Micro Merchants (`free` plan)**: Cashiers and shop owners who want an immediate, 100% offline POS with zero login friction.
  - **Growing Merchants (`pro_lite` plan)**: Owners who want cloud sync, backup/restore, and optional PIN/password protection with late/optional login.
  - **Multi-Channel F&B / Service Outlets (`pro` plan)**: Outlets using WhatsApp Bot (GOWA + Hermes AI), Web Customer Ordering, automated Midtrans payments, and KDS.
  - **Multi-Outlet / Enterprise (`pro_max` plan)**: Deferred to the final milestone.
- **Success Metrics**:
  - `free` users can open `KivoApp`, add products, and complete a cash/static-QRIS transaction in under 60 seconds with **zero login screens** and **zero network requests**.
  - 100% of local `free` data (products, stock, transactions, financial recap) persists reliably in local SQLite and migrates cleanly without data loss if the user upgrades to `pro_lite` or `pro`.
  - Locked `pro_lite` / `pro` features are clearly visible with lock/tier badges in `free` mode and never crash when tapped.

## 2. Scope & Plan Tier Matrix

### Plan Tiers Overview

| Capability | `free` (Priority 1) | `pro_lite` (Priority 2) | `pro` (Priority 3) | `pro_max` (Deferred) |
| :--- | :--- | :--- | :--- | :--- |
| **Execution Mode** | 100% Offline-only (Local SQLite) | Offline-first + Cloud Sync | Offline-first + Real-time Cloud | Multi-outlet Cloud |
| **Authentication / Login** | **No login** (direct access) | **Optional / Late login** (only when enabling sync/backup) | Required Outlet/Owner Auth | Multi-branch RBAC |
| **App PIN / Password Lock** | Locked (`pro_lite` badge) | **Included (Optional)** | Included | Included |
| **Menu / Product & Stock Management** | **Unlocked** (basic stock, categories, optional variants/toppings) | **Unlocked** | **Unlocked** | **Unlocked** |
| **Cashier POS & Cart** | **Unlocked** | **Unlocked** | **Unlocked** | **Unlocked** |
| **Payment Methods** | **Cash & Static QRIS / Manual Transfer** (no Midtrans) | Cash & Static QRIS / Manual Transfer | + **Automated Midtrans** | + Multi-merchant |
| **Financial Recap & Sales Reports** | **Unlocked** (local daily/weekly/monthly recap) | **Unlocked** (+ cloud history) | **Unlocked** (+ shift & audit) | Consolidated |
| **Cloud Sync & Backup/Restore** | Locked (`pro_lite` badge) | **Unlocked** | **Unlocked** | **Unlocked** |
| **WhatsApp Bot (GOWA + Hermes AI)** | Locked (`pro` badge) | Locked (`pro` badge) | **Unlocked** (toggleable) | **Unlocked** |
| **Web Customer Ordering** | Locked (`pro` badge) | Locked (`pro` badge) | **Unlocked** (toggleable) | **Unlocked** |
| **Kitchen Display System (KDS)** | **Unlocked (Optional Toggle)** | **Unlocked (Optional)** | **Unlocked** (+ real-time WebSocket) | **Unlocked** |

### In Scope (Current Rebuild Focus — Phase 1: `free` Scope + Core Redesign)
- Rebranding from legacy `PesenHub` to **Kivo.KasirPos** (`KivoApp` Flutter client & `KivoServer` Go backend) with new Kivo icon and wordmark assets.
- New UI/UX layout and design system inspired by `design/assets/design_reference.jpg` (Kivo Electric Blue `#0B5CFF`, Brand Navy `#051336`, crisp white cards on `#F6F8FC`).
- General POS product & stock model (`Stok: N`), with configurable settings to enable/disable stock tracking, F&B modules (variants/toppings), and optional **Dapur / KDS** in `free` mode.
- Clean **Free** header indicator (`Kivo` wordmark + `Free` badge + compact pulsing green/grey online-sync dot) without legacy dummy profile modals.
- Full `free` plan offline experience: Splash -> Beranda -> Kasir (grid + sticky cart) -> Pembayaran (Tunai / QRIS Statis / Transfer Manual) -> Kelola Produk -> Optional Dapur/KDS -> Laporan Penjualan / Rekap Keuangan -> Pengaturan (with Plan comparison sheet, **Login Portal** UI preview, and locked `pro_lite` / `pro` badges).

### Out of Scope (Current Milestone)
- `pro_max` multi-outlet / enterprise features (explicitly deferred to last).
- Live Midtrans, GOWA, Hermes, and live Portal Auth API activation in `free` mode (Portal Login in Pengaturan is UI-only preview until `TASK-008`).

## 3. Functional Requirements

| ID | Requirement | Priority | Acceptance Criteria |
| :--- | :--- | :--- | :--- |
| `FR-001` | **Kivo Brand & UI Redesign** | `P0` | Given the app launches, when Splash, Beranda, Kasir, Laporan, Kelola Produk, and Pengaturan render, then Kivo logo/wordmark, `Free` header badge + compact pulsing green/grey connectivity dot, and the Electric Blue (`#0B5CFF`) + Cool Off-White (`#F6F8FC`) design system are applied with zero legacy `PesenHub` or dummy `jenggirat` profile branding. |
| `FR-002` | **Zero-Login Offline Entry, Permissions, Business Preset & App Walkthrough (`free` Plan)** | `P0` | Given `plan == free`, when the user opens `KivoApp` for the first time, then **Splash** displays Kivo's brand & brief intro (*Tentang Kivo*), presents a **Perizinan Akses** step (Camera, Storage/Gallery, Notifications), prompts for **Nama Toko** and **Mode Usaha** (*Kasir Toko Umum* vs *Kedai Seblak / Prasmanan F&B*), saves preferences locally in SQLite, lands on **Beranda**, and displays an interactive spotlight **App Walkthrough / Product Tour** overlay pointing to key UI areas; subsequent launches go straight to **Beranda**. |
| `FR-003` | **Product, Stock (-/+), HPP, Multi-Channel Pricing & Archive (`free` Plan)** | `P0` | Given **Produk** (compact search + `+` add button on the right, no redundant header), users can set **Harga Modal (HPP)**, **Harga Multi-Kanal**, manage **Kategori** & **Kanal**, and **Arsipkan / Pulihkan** products (soft delete, never permanent delete). Given **Stok** shortcut from Beranda, a dedicated stock-only view provides quick `-` / `+` steppers per product. |
| `FR-004` | **Configurable Modifiers, Flexible Topping Prasmanan & Conditional Dapur KDS (`free` Plan)** | `P1` | Given **Pengaturan Toko**, when the user toggles F&B modifiers (variants/toppings), **Topping Prasmanan** (`buffet_prasmanan_enabled`), **Opsi Kuah** (`buffet_broth_enabled` + custom `buffet_broth_options`), **Opsi Level Pedas** (`buffet_spicy_enabled`), or **Aktifkan Dapur (KDS)**, then the POS checkout (including the **Prasmanan** builder sheet backed by the dedicated SQLite `toppings` table with per-topping `-`/`+` qty, portions, optional spicy level, optional custom broth type, and notes), bottom navigation (`KDS` tab appears only when KDS is enabled alongside `Riwayat`), and Dapur KDS workflow adapt immediately. |
| `FR-005` | **Offline Kasir POS (Grid/Row), Sticky Cart & KDS-Aware Checkout (`free` Plan)** | `P0` | Given **Kasir** (top bar `Kasir`, layout toggle Grid vs Row next to search), when completing **Tunai** or **QRIS Statis / Transfer Manual** (with optional customer name defaulting to `Customer 1, 2, 3...`, order note, and QRIS camera proof), then if KDS is OFF the transaction is recorded as `COMPLETED` into **Riwayat** (showing QRIS proof badge/preview); if KDS is ON, it enters **KDS** (`PENDING`) for `Mulai` -> `Siap` -> `Selesai`. |
| `FR-006` | **Local Financial Recap & Sales Reports (`free` Plan)** | `P0` | Given completed local transactions, when the user opens **Beranda** or **Laporan Penjualan**, then today's total sales, trend percentage, 7-day bar chart, transaction count, and recent activity list are computed accurately from local SQLite. |
| `FR-007` | **Plan Feature Gate, Plan Comparison & Login Portal UI Preview** | `P0` | Given `plan == free`, when viewing **Pengaturan**, then locked items (Cloud Sync, Backup & Restore, Password/PIN Lock, WA Bot & Web Order) display `Pro Lite` / `Pro` badges, a **Paket Kivo** sheet compares tiers, and a **Login Portal** bottom sheet provides the UI preview for future `Pro Lite`/`Pro` cloud login without executing network calls. |
| `FR-008` | **Pro Lite: Optional Late Login, PIN/Password & Cloud Sync** | `P1` | Given a user upgrades to `pro_lite`, when they choose to enable Cloud Sync or Backup & Restore, then they can authenticate via the Login Portal and optionally enable local PIN/password lock, migrating existing local SQLite data to `KivoServer`. |
| `FR-009` | **Pro: Multi-Channel OMS, WA Bot & Midtrans** | `P2` | Given `plan == pro`, when enabled in settings, then `KivoApp` connects to `KivoServer` for GOWA/Hermes WhatsApp orders, Web Customer Ordering, Midtrans webhook-verified payments, and real-time WebSocket KDS sync. |

## 4. Non-Functional Requirements

| ID | Category | Requirement | Target / Verification |
| :--- | :--- | :--- | :--- |
| `NFR-001` | Offline Reliability | `free` plan must operate with airplane mode / no server | 0 failed network calls in `free` mode; verified via unit/widget tests |
| `NFR-002` | Data Integrity | Local-to-cloud migration on `free` -> `pro_lite` upgrade preserves all IDs/totals | Idempotent sync keys; verified via migration tests |
| `NFR-003` | Security | Optional PIN/password in `pro_lite` stored hashed/securely; no secrets in repo | `flutter_secure_storage` / salted hash; verified by security audit |
| `NFR-004` | Accessibility & Ergonomics | Minimum 48x48 dp tap targets, clear Indonesian labels, high contrast | Verified via widget tests & `flutter analyze` |
