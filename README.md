<div align="center">

# FinLog

**Catat keuangan sekilat kirim chat — 100% offline-first untuk Android & iOS.**

[![Flutter](https://img.shields.io/badge/Flutter-Cross%20Platform-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%5E3.14.3-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/State-flutter__riverpod-0F766E?style=for-the-badge)](https://pub.dev/packages/flutter_riverpod)
[![SQLite](https://img.shields.io/badge/Database-SQLite%20Offline--First-003B57?style=for-the-badge&logo=sqlite&logoColor=white)](https://pub.dev/packages/sqflite)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-111827?style=for-the-badge)](#)

<br />

[Fitur Utama](#fitur) •
[Simulasi Chat](#simulasi) •
[Cara Kerja](#arsitektur) •
[Cara Menjalankan](#mulai) •
[Tech Stack & Struktur](#struktur) •
[Pengujian](#pengujian) •
[FAQ](#faq)

</div>

---

**FinLog** adalah aplikasi pencatat keuangan pribadi (*money manager*) berbasis Flutter yang menghilangkan form pencatatan konvensional. Cukup ketik aktivitas harianmu dengan bahasa Indonesia santai di kolom chat—misalnya `"Jajan 15 ribu indomaret"` atau `"Makan siang 35rb sama parkir 5k"`—lalu konfirmasi dengan satu ketukan.

> [!TIP]
> **Langsung jalan tanpa server!** Secara bawaan, FinLog memakai `LocalRegexParser` dan database SQLite lokal sehingga **100% berfungsi offline** tanpa internet atau API key. Mode Hybrid AI lewat Supabase Edge Function bersifat opsional.

---

### Preview Alur Interaksi

```text
┌──────────────────────────────────────────────────────────┐
│  [✓ Aman Jajan Hari Ini • Aman]         [⚙ Atur Budget]  │
│  Rp150.000                                               │
│  Terpakai hari ini Rp50.000 dari jatah Rp200.000         │
│  [███████░░░░░░░░░░░░░░░░░░░░░]                          │
│  Sisa Bulan Ini: Rp1,95 jt  • Tagihan: Rp500 rb • 10 hr  │
└──────────────────────────────────────────────────────────┘
                            │
                            ▼  User mengetik di chat bar bawah:
          "Jajan 15 ribu indomaret"   [Kirim ▶]
                            │
                            ▼  Muncul Kartu Konfirmasi 1-Tap:
┌──────────────────────────────────────────────────────────┐
│  ⚡ Konfirmasi 1-Tap  [Offline]                     [✕]  │
│  Jajan 15 ribu indomaret                                 │
│  [↑ Pengeluaran ▾] [Rp15.000 ▾] [Jajan ▾] [Cash ▾] [Hari ini ▾]
│                                                          │
│  Ketuk chip untuk ubah cepat              [✓ Simpan]     │
└──────────────────────────────────────────────────────────┘
                            │
                            ▼  Tap Simpan (Haptic Feedback):
   ✓ 1 transaksi tersimpan!                   [ URUNGKAN ]
```

---

<a id="fitur"></a>

## Fitur Utama

| Fitur | Ringkasan Kemampuan |
| :--- | :--- |
| **Chat Input + Konfirmasi 1-Tap** | Ketik transaksi seperti chat, periksa atau ketuk chip (**Tipe**, **Nominal**, **Kategori**, **Dompet**, **Tanggal**) untuk koreksi cepat lewat *bottom sheet*, lalu simpan dengan *haptic feedback* dan tombol **Urungkan**. |
| **Hybrid Parser (Offline + AI)** | Bekerja 100% offline dengan `LocalRegexParser`, atau hubungkan ke proxy Gemini API (`Supabase Edge Function`) dengan fallback otomatis ke offline saat gagal/tanpa sinyal. |
| **Indikator "Aman Jajan Hari Ini"** | Menghitung jatah pengeluaran aman hari ini dari **Budget Bulanan − Tagihan Tetap − Target Tabungan**, dengan status adaptif **Aman**, **Waspada**, atau **Melebihi Batas**. |
| **Multi-Dompet & Transfer Internal** | Seed awal **Cash**, **BCA**, dan **GoPay** (bisa tambah, edit warna/saldo, hapus). Otomatis membedakan transfer antar-dompet sendiri vs transfer keluar ke orang lain. |
| **Tanya Keuangan (Q&A SQLite)** | Ajukan pertanyaan langsung di kolom chat yang sama—dijawab instan dari query SQLite lokal tanpa internet. |
| **Auto-Learn Merchant** | Mengubah kategori suatu merchant pada kartu konfirmasi otomatis disimpan ke `merchant_rules` agar parsing berikutnya langsung menyesuaikan kebiasaanmu. |
| **Riwayat & Ringkasan Bulanan** | Riwayat dikelompokkan per hari dengan pencarian & filter (dompet, tipe, kategori), plus tab **Ringkasan** untuk arus kas bulanan dan breakdown kategori terbesar. |

---

<a id="simulasi"></a>

## Simulasi Interaktif: Ketik → Beres

Klik masing-masing kategori di bawah untuk melihat contoh nyata yang didukung oleh parser FinLog:

<details open>
<summary><strong>1. Pengeluaran Harian, Singkatan Nominal & Multi-Transaksi</strong></summary>

| Kamu Ketik di Chat | Hasil Parsing Otomatis |
| :--- | :--- |
| `Jajan 15 ribu indomaret` | Pengeluaran • `Rp15.000` • Kategori `Jajan` • Dompet `Cash` • Merchant `indomaret` |
| `Ngopi starbucks 25k pakai gopay` | Pengeluaran • `Rp25.000` • Kategori `Jajan` • Dompet `GoPay` • Merchant `starbucks` |
| `Beli sepatu 1,5jt pakai bca` | Pengeluaran • `Rp1.500.000` • Kategori `Belanja` • Dompet `BCA` |
| `Makan siang 35rb sama parkir 5k` | **2 draft sekaligus:** `Rp35.000` (`Makan & Minum`) + `Rp5.000` (`Transportasi`) |
| `Bayar kos 1,5jt via bca, bensin pertamina 30rb` | **2 draft sekaligus:** `Rp1.500.000` (`Tagihan`, `BCA`) + `Rp30.000` (`Transportasi`, `pertamina`) |
| `Kemarin makan bakso 22rb` | Pengeluaran • `Rp22.000` • Kategori `Makan & Minum` • Tanggal otomatis **Kemarin** |

</details>

<details>
<summary><strong>2. Transfer Antar-Dompet Sendiri vs Transfer ke Orang Lain</strong></summary>

FinLog membedakan perpindahan saldo antar-dompet milikmu dengan transfer keluar ke orang lain:

| Kamu Ketik di Chat | Tipe | Efek ke Saldo & Pengeluaran |
| :--- | :--- | :--- |
| `Topup gopay 200rb dari bca` | **Transfer** (`BCA` → `GoPay`) | Saldo `BCA` berkurang `Rp200.000`, saldo `GoPay` bertambah `Rp200.000` (tidak dihitung boros). |
| `Tarik tunai bca 500rb` | **Transfer** (`BCA` → `Cash`) | Saldo `BCA` berkurang `Rp500.000`, saldo `Cash` bertambah `Rp500.000`. |
| `Trasnfer ayah 1 juta` | **Pengeluaran** (`Keluarga`) | Meskipun typo (`trasnfer`), terdeteksi sebagai pengeluaran kategori `Keluarga` `Rp1.000.000`. |

</details>

<details>
<summary><strong>3. Pemasukan & Format Nominal Santai Indonesia</strong></summary>

- **Pemasukan**: `"Gajian 7,5jt masuk bca"` → Pemasukan `Rp7.500.000`, kategori `Gaji`, dompet `BCA`.
- **Bonus/THR**: `"Dapet bonus 500k"` → Pemasukan `Rp500.000`, kategori `Bonus`, dompet default `Cash`.
- **Nominal gabungan & titik**: `"Bayar listrik 1jt 250rb"` (`Rp1.250.000`), `"Makan warteg Rp45.000"` (`Rp45.000`).
- **Istilah santai/slang**: `setengah juta` (`Rp500.000`), `goban` (`Rp50.000`), `ceban` (`Rp10.000`), `goceng` (`Rp5.000`), `seceng` (`Rp1.000`).

</details>

<details>
<summary><strong>4. Tanya Keuangan (Q&A Lokal Langsung di Chat)</strong></summary>

Ketik pertanyaan langsung di kolom chat yang sama, FinLog akan menjawab dalam gelembung ringkas berdasarkan data SQLite lokal:

| Pertanyaan | Data yang Diperiksa | Contoh Jawaban FinLog |
| :--- | :--- | :--- |
| `Bulan ini habis berapa buat jajan?` | Total & jumlah transaksi kategori `Jajan` bulan berjalan | `Pengeluaran Jajan (bulan ini): Rp50.000 — Tercatat 2 transaksi...` |
| `Aman gak beli sepatu 300rb?` | Jatah harian *Aman Jajan*, sisa budget bulanan, & saldo dompet | Memberi status **Aman**, **Waspada** (melewati jatah harian), atau **Over Budget** |
| `Saldo gopay berapa?` | Saldo terkini dompet `GoPay` & total seluruh dompet | `Saldo dompet GoPay: Rp365.000` |
| `Kategori paling boros bulan ini?` | Breakdown pengeluaran per kategori | Menampilkan 3 kategori pengeluaran terbesar bulan ini |
| `Sisa aman jajan hari ini berapa?` | Kalkulator harian *SafeSpendCalculator* | Menampilkan sisa jatah aman hari ini beserta sisa hari di bulan berjalan |

</details>

<details>
<summary><strong>5. Walkthrough Auto-Learn Merchant</strong></summary>

1. Kamu mengetik `"Jajan 15 ribu indomaret"` → parser awal memetakan `indomaret` ke kategori **Jajan**.
2. Kamu mengetuk chip **Jajan** pada kartu konfirmasi dan menggantinya menjadi **Belanja** (muncul keterangan *"Akan diingat otomatis: 'indomaret' → Belanja"*).
3. Setelah kamu mengetuk **Simpan**, pola `indomaret → Belanja` tersimpan di tabel `merchant_rules`. Lain kali saat kamu mengetik `"Beli kebutuhan 28rb di indomaret"`, kategorinya langsung terpilih **Belanja**. Daftar aturan ini bisa dilihat atau dihapus di tab **Ringkasan**.

</details>

---

<a id="arsitektur"></a>

## Cara Kerja Hybrid Parser

```mermaid
flowchart TD
    A["Input Chat User (Transaksi / Pertanyaan)"] --> B["AiParserService"]
    B --> C{"API_BASE_URL terpasang & online?"}
    C -- Ya --> D["Supabase Edge Function: parse-finance (Gemini API)"]
    D -- Sukses --> F{"Deteksi Intent"}
    D -- Gagal / Timeout --> E["Fallback ke LocalRegexParser (Offline)"]
    C -- Tidak --> E
    E --> F
    F -- "add_transactions" --> G["Kartu Konfirmasi 1-Tap (Inline Chips)"]
    G --> H["Koreksi Kategori? Simpan ke merchant_rules"]
    H --> I["Simpan Atomik ke SQLite & Update Saldo Dompet + Undo"]
    F -- "query_finance" --> J["FinanceQaService (Query SQLite Lokal)"]
    J --> K["Gelembung Jawaban Q&A Ringkas"]
```

---

<a id="mulai"></a>

## Cara Menjalankan Proyek

### Prasyarat
- Flutter SDK terpasang (dengan Dart SDK `^3.14.3`)
- Emulator Android, Simulator iOS, atau perangkat fisik yang terhubung

### Quick Start (Mode Offline — Tanpa Backend)
```bash
git clone <URL_REPO_KAMU>
cd FinLog
flutter pub get
flutter run
```

<details>
<summary><strong>Opsional: Aktifkan Mode Hybrid AI (Supabase Edge Function + Gemini API)</strong></summary>

1. Pastikan [Supabase CLI](https://supabase.com/docs/guides/cli) terpasang, lalu deploy Edge Function yang sudah tersedia di `supabase/functions/parse-finance`:

   ```bash
   supabase login
   supabase link --project-ref <PROJECT_REF>
   supabase secrets set GEMINI_API_KEY=<YOUR_GEMINI_API_KEY>
   supabase functions deploy parse-finance
   ```

   *(Opsional: set secret `GEMINI_MODEL` jika ingin memakai model selain default `gemini-3.5-flash-lite`.)*

2. Jalankan Flutter dengan `--dart-define`:

   ```bash
   flutter run \
     --dart-define=API_BASE_URL=https://<PROJECT_REF>.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=<YOUR_SUPABASE_ANON_KEY>
   ```

</details>

<details>
<summary><strong>Install di iPhone (iOS) Tanpa Mac — via GitHub Actions + Sideloadly/AltStore</strong></summary>

1. Push repo ke GitHub (branch `main`/`master` atau tag `v1.0.0`), lalu buka tab **Actions → Build iOS (.ipa)** (atau halaman **Releases** jika lewat tag).
2. Download artifact **`FinLog-iOS-unsigned`** dan ekstrak untuk mendapatkan file `FinLog-iOS-unsigned.ipa`.
3. Di PC Windows, install **Sideloadly** (atau **AltStore**), sambungkan iPhone via kabel USB, masukkan file `.ipa`, login menggunakan Apple ID biasa (gratis), lalu klik **Start**.
4. Di iPhone, buka **Settings → General → VPN & Device Management** → ketuk Apple ID kamu → pilih **Trust** (pada iOS 16+, aktifkan juga **Settings → Privacy & Security → Developer Mode**).
5. Dengan Apple ID gratis, aplikasi perlu di-refresh setiap 7 hari (bisa pakai fitur Wi-Fi refresh di Sideloadly/AltStore).

</details>

> [!IMPORTANT]
> **Keamanan API Key:** `GEMINI_API_KEY` tidak pernah disimpan di kode Dart/Flutter. Kunci hanya disimpan di environment secret Supabase Edge Function, dan Flutter hanya memanggil endpoint proxy via `--dart-define=API_BASE_URL`.

---

<a id="struktur"></a>

## Tech Stack & Struktur Proyek

| Lapisan | Teknologi |
| :--- | :--- |
| **UI & Framework** | Flutter (Material 3 / `material_ui`, Dart SDK `^3.14.3`) |
| **State Management** | `flutter_riverpod` (`AsyncNotifier`, `Notifier`, `Provider`) |
| **Database Lokal** | `sqflite` + `path` (`sqflite_common_ffi` untuk pengujian desktop) |
| **Navigasi** | `go_router` (`StatefulShellRoute.indexedStack`) |
| **Formatting & Lokal** | `intl` (format Rupiah `Rp15.000` & tanggal `id_ID`) |
| **Networking** | `dio` |
| **AI Backend Proxy (Opsional)** | Supabase Edge Function (Deno / TypeScript) + Gemini API |

<details>
<summary><strong>Lihat Struktur Folder Proyek</strong></summary>

```text
lib/
├── core/
│   ├── constants/      # SeedData dompet (Cash, BCA, GoPay), kategori default, & budget awal
│   ├── database/       # AppDatabase SQLite (wallets, categories, transactions, merchant_rules, budget_settings)
│   ├── models/         # Wallet, Category, TransactionModel, MerchantRule, BudgetSettings
│   ├── theme/          # AppTheme (Material 3) & AppIcons mapping
│   └── utils/          # CurrencyFormatter (Rupiah & tanggal) dan SafeSpendCalculator
├── features/
│   ├── dashboard/      # AppShell, HomeScreen, SummaryScreen, dan SafeSpendCard
│   ├── insights/       # FinanceQaService (Q&A SQLite) dan QaBubbleCard
│   ├── parser/         # ParseResult/Models, LocalRegexParser (offline), dan AiParserService
│   ├── transactions/   # Riverpod providers, ChatInputBar, TransactionConfirmCard, TransactionHistorySection
│   └── wallets/        # WalletCarousel & bottom sheet tambah/edit/hapus dompet
└── main.dart           # Entry point, inisialisasi locale id_ID, dan konfigurasi GoRouter

supabase/
└── functions/
    └── parse-finance/  # Edge Function proxy Gemini API (index.ts & panduan deploy)

test/
├── core_database_test.dart       # Formatter, SafeSpendCalculator, seed, & transaksi atomik SQLite
├── parser_test.dart              # 18 skenario LocalRegexParser & fallback AiParserService
├── qa_and_autolearn_test.dart    # Query Q&A lokal SQLite & auto-learn merchant_rules
└── widget_test.dart              # Alur UI chat input -> konfirmasi 1-Tap -> simpan -> Q&A -> ringkasan
```

</details>

---

<a id="pengujian"></a>

## Pengujian & Analisis Kode

Jalankan static analysis dan seluruh test suite dengan perintah berikut:

```bash
flutter analyze
flutter test
```

| File Pengujian | Fokus Pengujian |
| :--- | :--- |
| `test/core_database_test.dart` | Format Rupiah/tanggal, kalkulasi *Aman Jajan Hari Ini*, seed otomatis, transaksi atomik + undo, dan upsert `merchant_rules` |
| `test/parser_test.dart` | Parsing nominal santai (`15rb`, `25k`, `1,5jt`, `1jt 250rb`), typo (`trasnfer`), multi-transaksi, transfer internal, Q&A, serta fallback `AiParserService` |
| `test/qa_and_autolearn_test.dart` | Eksekusi Q&A lokal ke SQLite dan override kategori dari aturan `merchant_rules` |
| `test/widget_test.dart` | Simulasi end-to-end UI: input chat → kartu konfirmasi 1-Tap → simpan → snackbar *Urungkan* → tanya Q&A → tab Ringkasan |

---

<a id="faq"></a>

## FAQ Singkat

<details>
<summary><strong>Apakah FinLog bisa dipakai tanpa koneksi internet dan tanpa Gemini API Key?</strong></summary>

Bisa. Selama `API_BASE_URL` tidak diatur atau perangkat sedang offline, FinLog otomatis menggunakan `LocalRegexParser` di perangkat dan menyimpan semua data ke database SQLite lokal.

</details>

<details>
<summary><strong>Bagaimana jika salah mencatat atau ingin membatalkan transaksi yang baru disimpan?</strong></summary>

Begitu mengetuk **Simpan**, muncul snackbar dengan tombol **Urungkan** yang langsung menghapus transaksi dan mengembalikan saldo dompet secara atomik. Kamu juga bisa mengetuk transaksi di daftar riwayat kapan saja untuk melihat detail atau menghapusnya (juga dilengkapi **Urungkan**).

</details>

<details>
<summary><strong>Bagaimana cara mengubah atau menghapus aturan auto-learn merchant?</strong></summary>

Buka tab **Ringkasan** di navigasi bawah, lalu gulir ke bagian **Aturan Merchant Otomatis**. Di sana kamu dapat melihat seluruh pola merchant yang sudah dipelajari beserta jumlah pemakaiannya, dan menghapus aturan tertentu dengan ikon tempat sampah.

</details>
