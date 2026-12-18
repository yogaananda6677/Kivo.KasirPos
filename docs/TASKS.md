# Dependency-Ordered Implementation Tasks

- **Project Name**: `Kivo.KasirPos`
- **Status**: `ACTIVE` (Phase 1 Documentation Gate — Ready for User Approval)
- **Last Updated**: `2026-11-27`

> Execute tasks strictly in order. Do not mark `[x]` until implementation matches `docs/PRD.md` + `docs/ARCHITECTURE.md` AND verification commands pass.

## Task List

### [x] TASK-001: Kivo Brand & Theme System Redesign (`KivoApp`)
- **Traces To**: `FR-001`, `ARCHITECTURE §2, §7 (ADR-003)`, `Design.md`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `None`
- **Deliverables**:
  - Update `KivoApp/pubspec.yaml` & `lib/theme/` to implement the Kivo Electric Blue (`#0B5CFF`), Brand Navy (`#051336`), Ice Blue (`#EEF4FF`), and Cool Off-White (`#F6F8FC`) theme.
  - Update Splash screen to display `kivo_icon.png`, `kivo_wordmark.png`, and *"Business, made simple."*
  - Remove remaining legacy `PesenHub` UI strings/assets in `KivoApp` while keeping `KivoServer` untouched for `free` phase.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`


### [x] TASK-002: Plan Entitlement & Zero-Login Offline Bootstrap (`free` Plan Core)
- **Traces To**: `FR-002`, `FR-007`, `NFR-001`, `ARCHITECTURE §2, §3 (ADR-001, ADR-002)`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-001`
- **Deliverables**:
  - Implement `PlanTier` (`free`, `proLite`, `pro`, `proMax`) and `FeatureGate` service in `KivoApp/lib/core/`.
  - Update `bootstrap/` so `PlanTier.free` skips login/auth completely: on first launch, Splash transitions to a brief **Tentang Kivo** intro + **Masukkan Nama Toko** setup (saved to SQLite `app_settings`), then lands on **Beranda** ready to use offline; subsequent launches go straight to **Beranda**.
  - Build reusable `LockedFeatureBadge` (`Pro Lite` / `Pro`) and upgrade info bottom sheet.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`


### [x] TASK-003: Beranda Dashboard & Responsive Navigation Shell
- **Traces To**: `FR-001`, `FR-006`, `Design.md`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-002`
- **Deliverables**:
  - Implement new **Beranda** matching `design/assets/design_reference.jpg`: greeting + outlet header (`Toko Kita`), hero blue KPI card (*Total Penjualan Hari Ini* + `%` trend), 2×2 quick actions (*Kasir/Transaksi*, *Produk*, *Laporan*, *Pengaturan*), and *Aktivitas Terbaru*.
  - Implement mobile bottom nav (*Beranda*, *Kasir/Transaksi*, *Produk*, *Lainnya*) and tablet/desktop rail with Kivo logo.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`


### [x] TASK-004: General Product & Stock Management + Configurable Modifiers (`free` Plan)
- **Traces To**: `FR-003`, `FR-004`, `ARCHITECTURE §3`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-002`
- **Deliverables**:
  - Update local SQLite schema & DAOs for `products` with `stock_qty`, category, image, and optional variants/toppings flags.
  - Implement **Kelola Produk** screen matching reference layout (search bar, `+` add button, thumbnail, price, `Stok: N` badge, `⋮` actions).
  - Add toggles in **Pengaturan Toko** to enable/disable stock tracking and F&B variants/toppings.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`


### [x] TASK-005: Offline Kasir POS, Sticky Cart & Cash/Static-QRIS Checkout (`free` Plan)
- **Traces To**: `FR-005`, `NFR-001`, `ARCHITECTURE §3, §4`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-003`, `TASK-004`
- **Deliverables**:
  - Redesign **Kasir** screen: search bar (`Cari produk...`), multi-column product grid, and sticky bottom **Keranjang** sheet (`- qty +` steppers, *Hapus Semua*, `Bayar >`).
  - Implement offline checkout supporting **Tunai** (with change calculation) and **QRIS Statis / Transfer Manual** (without Midtrans).
  - Automatically record `transactions`, `transaction_items`, `cash_flows`, and decrement `stock_qty` in local SQLite.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`


### [x] TASK-006: Local Financial Recap & Sales Report (`free` Plan)
- **Traces To**: `FR-006`, `NFR-001`, `ARCHITECTURE §3`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-005`
- **Deliverables**:
  - Implement **Laporan Penjualan** screen: date-range filter (*7 Hari Terakhir*, *Hari Ini*, *Bulan Ini*), rounded blue bar chart, *Total Penjualan*, *Jumlah Transaksi*, and manual income/expense recap from local SQLite.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`


### [x] TASK-007: Settings, Drawer & Locked Feature Gates (`free` Plan Completion)
- **Traces To**: `FR-007`, `Design.md`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-002`, `TASK-003`
- **Deliverables**:
  - Implement **Pengaturan** / Drawer matching reference (blue outlet header, *Sinkronisasi* [`Pro Lite`], *Backup & Restore* [`Pro Lite`], *Kunci PIN/Password* [`Pro Lite`], *WhatsApp Bot & Web Order* [`Pro`], *Pengaturan Toko*, *Tentang Kivo*).
  - Verify all `free` plan workflows work end-to-end offline with zero network calls.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`


### [ ] TASK-008: Pro Lite — Optional Late Login, PIN/Password Lock & Cloud Sync
- **Traces To**: `FR-008`, `NFR-002`, `NFR-003`, `ARCHITECTURE §3, §4`
- **Owner Subagent**: `agentsv2-backend`, `agentsv2-mobile`
- **Depends On**: `TASK-007`
- **Deliverables**:
  - Implement optional late login + `pro_lite` sync/backup endpoints in `KivoServer` and client sync migration in `KivoApp`.
  - Implement optional local PIN/password lock using `flutter_secure_storage`.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoServer && go test ./...`
  - `cd KivoApp && flutter analyze && flutter test`

### [ ] TASK-009: Pro — Multi-Channel OMS, WA Bot (GOWA/Hermes), Midtrans & KDS
- **Traces To**: `FR-009`, `FR-004`, `ARCHITECTURE §4`
- **Owner Subagent**: `agentsv2-backend`, `agentsv2-mobile`
- **Depends On**: `TASK-008`
- **Deliverables**:
  - Wire existing `KivoServer` GOWA, Hermes, Web Customer, Midtrans, and WebSocket KDS features behind `PlanTier.pro` and configurable outlet toggles.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoServer && go test ./...`
  - `cd KivoApp && flutter analyze && flutter test`

### [x] TASK-010: Free Optional KDS Unlock, Header Free/Pulse Indicator, Bugfix Legacy Profile & Login Portal UI Preview
- **Traces To**: `FR-001`, `FR-004`, `FR-007`, `ARCHITECTURE §2, §3`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-007`
- **Deliverables**:
  - Unlock `AppFeature.kdsMode` in `PlanTier.free` (`plan_entitlement.dart`), persist `enable_kds_mode` in `AppSettingsRepository` (default `false`), add `Aktifkan Dapur (KDS)` toggle in `StoreSettingsCard`, and wire `kdsEnabled` to `QuickMenuCard` / `AppShell` (updating locked row label to `WA Bot & Web Order`).
  - Remove legacy dummy `ProfileSheet` (`Yoga Ananda` / `admin@jenggirat.com`) and redundant header avatar/gear buttons in `PlanTier.free`.
  - Update `AppShell` top bar: replace `Offline` pill with `Free` badge, display `Kivo` font/wordmark, and add a compact pulsing green dot (when online/syncing) or grey dot (when offline).
  - Add **Paket Kivo** (`Free`, `Pro Lite`, `Pro`) comparison sheet & **Login Portal** UI-only bottom sheet in `FreeSettingsView`.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`


### [x] TASK-011: HPP, Configurable Multi-Channel Pricing & Category/Channel Management (`Kelola Produk`)
- **Traces To**: `FR-003`, `ARCHITECTURE §3`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-004`
- **Deliverables**:
  - Add `SalesChannelConfig` model & `sales_channels_json` persistence in `AppSettingsRepository` with seeded defaults (`WhatsApp`, `ShopeeFood`, `GoFood`, `GrabFood`, `Web Order`), supporting add, edit, and On/Off (`isActive`) toggle.
  - Add `upsertCategory` / `ensureDefaultCategories` support in `MenuLocalRepository` & `MenuController` so default categories (`Umum`, `Makanan`, `Minuman`, `Snack`, `Jasa`) and custom categories can be added, edited, and toggled On/Off (`isActive`).
  - Expose **Harga Modal (HPP)** and **Harga Multi-Kanal** inputs in `ProductFormSheet` (persisting `hppAmount` & `channelPrices`), plus quick bottom-sheet managers for **Kelola Kategori** and **Kelola Kanal** from `ProductManagementView`.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`


### [x] TASK-012: Switch Thumb Bugfix, `kds_enabled` Transaction Column & Dynamic `KDS` / `Riwayat` Bottom Nav
- **Traces To**: `FR-004`, `FR-005`, `ARCHITECTURE §3`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-010`, `TASK-011`
- **Deliverables**:
  - Fix `Varian & Topping` `Switch` in `ProductFormSheet` (`activeThumbColor: Colors.white`, `activeTrackColor: AppColors.primary`).
  - Add `kds_enabled` (`0`/`1`) and `order_status` columns to SQLite `transactions` (DB v14 migration) and `LocalTransaction`.
  - Update POS checkout so `kdsEnabled == false` completes directly (`COMPLETED`), while `kdsEnabled == true` creates a `PENDING` order for KDS (`Mulai` -> `Siap` -> `Selesai`).
  - Rename `Transaksi` queue destination to **KDS** (hidden from mobile bottom nav when KDS is disabled) and add **Riwayat** (`HistoryView` backed by local SQLite transactions) to mobile bottom nav (`Beranda`, `Kasir`, `[KDS]`, `Riwayat`, `Profil`).
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`


### [x] TASK-013: Onboarding Permissions, Riwayat QRIS Proof, Dedicated Stok (`-`/`+`), Product Archive & Kasir Grid/Row Layout
- **Traces To**: `FR-002`, `FR-003`, `FR-005`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-012`
- **Deliverables**:
  - Add `permission_handler` + `CAMERA`, `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE` in `AndroidManifest.xml`, and `PermissionOnboardingScreen` during onboarding (`Intro` -> `Permissions` -> `StoreSetup`).
  - Show QRIS payment proof badge/thumbnail in `HistoryView` transaction cards (and full view in `OrderDetailView`).
  - Create dedicated `StockManagementView` with quick `-` / `+` steppers on Beranda's **Stok** shortcut.
  - Remove `Kelola Produk` header in `ProductManagementView`, move `+` button to the right of Search, and replace permanent delete with **Arsipkan / Pulihkan** (soft delete `is_active = 0`) while hiding archived items from Kasir.
  - Change Kasir top bar title to `Kasir` (remove `— Buat Pesanan`) and add Grid/Row layout toggle button to the right of Kasir Search.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`


### [x] TASK-014: Topping Prasmanan Feature (Dedicated `toppings` SQLite Table, Settings Toggle, Master Management & POS Prasmanan Builder)
- **Traces To**: `FR-004`, `FR-005`, `ARCHITECTURE §3`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-013`
- **Deliverables**:
  - Add `buffet_prasmanan_enabled` setting in `AppSettingsRepository` and toggle in `FreeSettingsView`.
  - Add dedicated SQLite `toppings` table (DB v16 migration) + `ToppingItem` model + `ToppingLocalRepository` (CRUD, stock adjust, soft-archive, default Prasmanan topping seeder).
  - Add `ToppingManagementView` accessible from **Produk** (`Kelola Topping`) when `buffet_prasmanan_enabled` is enabled (or anytime to pre-configure toppings).
  - Add **Prasmanan** builder button & `BuffetBuilderSheet` in `OfflinePosWorkspace` (modeled after `seblak_kasir`'s `BuffetSelection` & `_BuffetBuilderSheet`: topping `-`/`+` qty, portions, spicy level, broth type, notes, live total) + `CartItem.toppingComponents` & stock decrement in `TransactionLocalRepository.recordOfflineCheckout`.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`



### [x] TASK-015: Flexible Prasmanan Broth/Spicy Options, Onboarding Business Preset & Interactive App Walkthrough Product Tour
- **Traces To**: `FR-002`, `FR-004`, `ADR-004`
- **Owner Subagent**: `agentsv2-mobile`
- **Depends On**: `TASK-014`
- **Deliverables**:
  - Make **Kuah** and **Level Pedas** flexible in `AppSettingsRepository` (`buffet_broth_enabled`, `buffet_broth_options`, `buffet_spicy_enabled`, `product_tour_completed`, `business_preset`), configurable in `StoreSettingsCard` (toggles + add/remove custom broth options), and respected in `BuffetBuilderSheet` & `BuffetSelection`.
  - Add **Mode Usaha / Preset Dashboard** selector in `StoreSetupScreen` (*Kasir Toko Umum* vs *Kedai Seblak / Prasmanan F&B*) that configures initial settings (`buffet_prasmanan_enabled`, `kds_mode_enabled`, `buffet_broth_enabled`, `buffet_spicy_enabled`) on submit.
  - Build `ProductTourOverlay` (dark backdrop + spotlight cutout around real `AppShell` UI targets + pointer-arrow callout card with step counter, `Lanjut`/`Selesai`, and close `×`) shown on first entry into `AppShell` and replayable from Settings.
- **Docs-Alignment & Verification Commands**:
  - `cd KivoApp && flutter analyze && flutter test`
