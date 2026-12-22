<div align="center">

# FinLog

**Catat, edit, dan evaluasi keuangan sekilat kirim chat — Cloud Sync (Supabase) & Offline-First untuk Android, iOS, Desktop, dan Web.**

[![Flutter](https://img.shields.io/badge/Flutter-Cross%20Platform-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%5E3.14.3-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/State-flutter__riverpod-0F766E?style=for-the-badge)](https://pub.dev/packages/flutter_riverpod)
[![Supabase](https://img.shields.io/badge/Cloud-Supabase%20%2B%20SQLite-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)
[![Download](https://img.shields.io/badge/Download-Android%20APK%20%7C%20iOS%20IPA-0F766E?style=for-the-badge&logo=github)](https://github.com/drianft/FinLog/releases)

<br />

[Download & Install](#download) •
[Fitur Utama](#fitur) •
[Simulasi Chat](#simulasi) •
[Cara Kerja](#arsitektur) •
[Cara Menjalankan](#mulai) •
[Tech Stack & Struktur](#struktur) •
[Pengujian](#pengujian) •
[FAQ](#faq)

</div>

---

**FinLog** adalah aplikasi pencatat keuangan pribadi (*money manager*) berbasis Flutter yang menghilangkan ribetnya form pencatatan konvensional. Cukup ketik aktivitas harianmu dengan bahasa Indonesia santai di kolom chat—misalnya `"Jajan 15 ribu indomaret"`, `"Makan siang 35rb sama parkir 5k"`, atau bahkan perintah edit seperti `"Ubah makan kemarin jadi 25rb"`—lalu konfirmasi dengan satu ketukan.

> [!TIP]
> **Siap Offline & Cloud!** Secara bawaan tanpa konfigurasi, FinLog langsung berjalan **100% offline** memakai `LocalRegexParser` dan penyimpanan lokal (SQLite di Android/iOS/Desktop, `SharedPreferences` di Web). Jika `API_BASE_URL` dan `SUPABASE_ANON_KEY` diisi, FinLog otomatis mengaktifkan **Login + Cloud Sync Supabase** serta **Hybrid AI Parser (Gemini)**.

---

<a id="download"></a>

## Download & Install (Android `.apk` & iOS `.ipa`)

Build resmi untuk Android dan iOS dibangkitkan otomatis oleh GitHub Actions ([`build-android.yml`](.github/workflows/build-android.yml) & [`build-ios.yml`](.github/workflows/build-ios.yml)) setiap kali ada push ke `master` atau rilis tag `v*`:

| Platform | Nama File | Link Unduh |
| :--- | :--- | :--- |
| **Android** | `FinLog-Android.apk` | [GitHub Releases](https://github.com/drianft/FinLog/releases) • [Actions Artifact](https://github.com/drianft/FinLog/actions/workflows/build-android.yml) |
| **iOS (iPhone/iPad)** | `FinLog-iOS-unsigned.ipa` | [GitHub Releases](https://github.com/drianft/FinLog/releases) • [Actions Artifact](https://github.com/drianft/FinLog/actions/workflows/build-ios.yml) |

<details open>
<summary><strong>Cara Install di Android (<code>.apk</code>)</strong></summary>

1. Unduh **`FinLog-Android.apk`** dari halaman [GitHub Releases](https://github.com/drianft/FinLog/releases) (atau dari hasil build terbaru di tab **Actions → Build Android (.apk) → Artifacts → `FinLog-Android`**).
2. Buka file `.apk` tersebut di HP Android kamu.
3. Jika diminta izin *Install unknown apps* (*Sumber tidak dikenal*), aktifkan untuk browser/file manager yang dipakai, lalu ketuk **Install**.
4. *(Alternatif lokal di PC Windows/Mac)*: bangun langsung dengan `flutter build apk --release` lalu ambil file dari `build/app/outputs/flutter-apk/app-release.apk`.

</details>

<details>
<summary><strong>Cara Install di iPhone / iOS (<code>.ipa</code> Tanpa Mac — via Sideloadly / AltStore)</strong></summary>

1. Unduh **`FinLog-iOS-unsigned.ipa`** dari halaman [GitHub Releases](https://github.com/drianft/FinLog/releases) (atau dari tab **Actions → Build iOS (.ipa) → Artifacts → `FinLog-iOS-unsigned`**, lalu ekstrak `.zip`-nya).
2. Di PC Windows atau Mac, install **[Sideloadly](https://sideloadly.io/)** (atau **[AltStore](https://altstore.io/)**), sambungkan iPhone via kabel USB.
3. Drag & drop file `FinLog-iOS-unsigned.ipa` ke Sideloadly, masukkan Apple ID biasa (gratis), lalu klik **Start**.
4. Di iPhone, buka **Settings → General → VPN & Device Management** → ketuk Apple ID kamu → pilih **Trust**. Pada iOS 16+, aktifkan juga **Settings → Privacy & Security → Developer Mode**.
5. Dengan Apple ID gratis, aplikasi perlu di-refresh tiap 7 hari (bisa otomatis lewat Wi-Fi refresh di Sideloadly/AltStore).

</details>

<details>
<summary><strong>Cara Membuat Rilis Baru (Otomatis Terbitkan <code>.apk</code> & <code>.ipa</code> Sekaligus)</strong></summary>

1. Di repositori GitHub, buka **Settings → Secrets and variables → Actions** dan pastikan secret berikut sudah terisi (opsional jika hanya ingin mode offline):
   - `API_BASE_URL` → `https://<PROJECT_REF>.supabase.co`
   - `SUPABASE_ANON_KEY` → `<SUPABASE_PUBLISHABLE_OR_ANON_KEY>`
2. Buat tag versi dan push ke GitHub:
   ```bash
   git tag v1.0.0
   git push origin master --tags
   ```
3. Kedua workflow (`Build Android (.apk)` dan `Build iOS (.ipa)`) otomatis berjalan dan mengunggah **`FinLog-Android.apk`** serta **`FinLog-iOS-unsigned.ipa`** ke satu halaman **GitHub Release** (`FinLog v1.0.0`).

</details>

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
│  ⚡ Konfirmasi 1-Tap  [Offline / AI]                [✕]  │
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
| **Edit & Hapus Transaksi (Chat & Manual)** | Ubah atau hapus transaksi satuan maupun massal langsung lewat chat bahasa natural (dengan kartu pratinjau `EditConfirmCard` sebelum diterapkan), atau edit langsung dari detail riwayat di Beranda & Kalender. |
| **Hybrid Parser (Offline + Gemini AI)** | Bekerja 100% offline dengan `LocalRegexParser`, atau terhubung ke proxy Gemini API (`Supabase Edge Function`) dengan fallback otomatis ke offline saat gagal/tanpa sinyal. |
| **Indikator "Aman Jajan Hari Ini" & Evaluasi Budget** | Menghitung jatah pengeluaran aman harian dari **Budget Bulanan − Tagihan Tetap − Target Tabungan** (dengan proteksi anti *double-count* untuk kategori tagihan tetap seperti `Tagihan`, `Keluarga`, `Internet`, `Utang`, `Cicilan`), plus kartu **Evaluasi Keuangan** bulanan. |
| **Tab Kalender Keuangan & Filter Tanggal Cepat** | Tab **Kalender** khusus di navbar bawah dengan grid harian (menampilkan nominal ringkas & titik indikator pengeluaran/pemasukan/transfer) + filter cepat di Beranda (**Semua · Hari ini · Kemarin · 7 Hari · Bulan ini · Pilih Tanggal**). |
| **Impor & Ekspor Excel (`.xlsx`) & `.csv`** | Ekspor laporan multi-sheet (Dashboard + sheet per bulan) dan impor transaksi dari `.xlsx`/`.csv` dengan pemisahan otomatis kolom **Transfer** & **Dompet Tujuan** (tarik tunai, top-up e-wallet, transfer antar bank). |
| **Cloud Sync Supabase + Offline-First** | Mendukung akun login/register via **Supabase Auth** & penyimpanan cloud PostgreSQL (`supabase/schema.sql`), dengan fallback lokal SQLite (`sqflite`/`sqflite_common_ffi`) & `SharedPreferences` di Web. |
| **Multi-Dompet & Transfer Internal** | Seed awal **Cash**, **Bank**, dan **E-Wallet** (bisa rename, tambah, edit warna/saldo, hapus). Otomatis membedakan transfer antar-dompet sendiri vs transfer keluar ke orang lain. |
| **Tanya Keuangan (Q&A Chat)** | Ajukan pertanyaan keuangan langsung di kolom chat (pengeluaran per kategori, pengeluaran *kemarin/hari ini/bulan ini*, cek aman beli barang, saldo dompet, hingga evaluasi budget). |
| **Auto-Learn Merchant** | Mengubah kategori suatu merchant pada kartu konfirmasi otomatis disimpan ke `merchant_rules` agar parsing berikutnya langsung menyesuaikan kebiasaanmu. |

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
<summary><strong>2. Edit & Hapus Transaksi Lewat Chat (dengan Pratinjau)</strong></summary>

| Kamu Ketik di Chat | Aksi yang Dideteksi |
| :--- | :--- |
| `Ubah jajan indomaret hari ini jadi 20rb` | Pratinjau ubah nominal transaksi `indomaret` hari ini → `Rp20.000` |
| `Pindahkan semua transaksi cash kemarin ke bca` | Pratinjau ubah dompet massal transaksi kemarin dari `Cash` → `BCA` |
| `Ganti kategori starbucks jadi Makan & Minum` | Pratinjau ubah kategori transaksi `starbucks` |
| `Hapus transaksi parkir terakhir` | Pratinjau hapus transaksi terakhir yang cocok sebelum dikonfirmasi |

</details>

<details>
<summary><strong>3. Transfer Antar-Dompet Sendiri vs Transfer ke Orang Lain</strong></summary>

FinLog membedakan perpindahan saldo antar-dompet milikmu dengan transfer keluar ke orang lain:

| Kamu Ketik di Chat | Tipe | Efek ke Saldo & Pengeluaran |
| :--- | :--- | :--- |
| `Topup gopay 200rb dari bca` | **Transfer** (`BCA` → `GoPay`) | Saldo `BCA` berkurang `Rp200.000`, saldo `GoPay` bertambah `Rp200.000` (tidak dihitung boros). |
| `Tarik tunai bca 500rb` | **Transfer** (`BCA` → `Cash`) | Saldo `BCA` berkurang `Rp500.000`, saldo `Cash` bertambah `Rp500.000`. |
| `Trasnfer ayah 1 juta` | **Pengeluaran** (`Keluarga`) | Meskipun typo (`trasnfer`), terdeteksi sebagai pengeluaran kategori `Keluarga` `Rp1.000.000`. |

</details>

<details>
<summary><strong>4. Pemasukan & Format Nominal Santai Indonesia</strong></summary>

- **Pemasukan**: `"Gajian 7,5jt masuk bca"` → Pemasukan `Rp7.500.000`, kategori `Gaji`, dompet `BCA`.
- **Bonus/THR**: `"Dapet bonus 500k"` → Pemasukan `Rp500.000`, kategori `Bonus`, dompet default `Cash`.
- **Nominal gabungan & titik**: `"Bayar listrik 1jt 250rb"` (`Rp1.250.000`), `"Makan warteg Rp45.000"` (`Rp45.000`).
- **Istilah santai/slang**: `setengah juta` (`Rp500.000`), `goban` (`Rp50.000`), `ceban` (`Rp10.000`), `goceng` (`Rp5.000`), `seceng` (`Rp1.000`).

</details>

<details>
<summary><strong>5. Tanya Keuangan (Q&A Langsung di Chat)</strong></summary>

Ketik pertanyaan langsung di kolom chat yang sama, FinLog akan menjawab dalam gelembung ringkas berdasarkan data transaksimu:

| Pertanyaan | Data yang Diperiksa | Contoh Jawaban FinLog |
| :--- | :--- | :--- |
| `Kemarin habis berapa?` | Total pengeluaran tanggal kemarin | `Total pengeluaran kemarin: Rp25.000` |
| `Bulan ini habis berapa buat jajan?` | Total & jumlah transaksi kategori `Jajan` bulan berjalan | `Pengeluaran Jajan (bulan ini): Rp50.000 — Tercatat 2 transaksi...` |
| `Aman gak beli sepatu 300rb?` | Jatah harian *Aman Jajan*, sisa budget bulanan, & saldo dompet | Memberi status **Aman**, **Waspada**, atau **Over Budget** |
| `Evaluasi budget bulan ini` | Pemasukan, pengeluaran pokok, tagihan tetap, & saran budget | Memberi ringkasan kesehatan keuangan & rekomendasi budget |
| `Saldo gopay berapa?` | Saldo terkini dompet `GoPay` & total seluruh dompet | `Saldo dompet GoPay: Rp365.000` |
| `Kategori paling boros bulan ini?` | Breakdown pengeluaran per kategori | Menampilkan 3 kategori pengeluaran terbesar bulan ini |

</details>

<details>
<summary><strong>6. Walkthrough Auto-Learn Merchant</strong></summary>

1. Kamu mengetik `"Jajan 15 ribu indomaret"` → parser awal memetakan `indomaret` ke kategori **Jajan**.
2. Kamu mengetuk chip **Jajan** pada kartu konfirmasi dan menggantinya menjadi **Belanja** (muncul keterangan *"Akan diingat otomatis: 'indomaret' → Belanja"*).
3. Setelah mengetuk **Simpan**, pola `indomaret → Belanja` tersimpan di `merchant_rules`. Lain kali saat mengetik `"Beli kebutuhan 28rb di indomaret"`, kategorinya langsung terpilih **Belanja**. Daftar aturan ini bisa dilihat atau dihapus di tab **Ringkasan**.

</details>

---

<a id="arsitektur"></a>

## Cara Kerja Hybrid Parser & Penyimpanan

```mermaid
flowchart TD
    A["Input Chat User (Catat / Edit / Tanya)"] --> B["AiParserService"]
    B --> C{"API_BASE_URL terpasang & online?"}
    C -- Ya --> D["Supabase Edge Function: parse-finance (Gemini API)"]
    D -- Sukses --> F{"Deteksi Intent"}
    D -- Gagal / Timeout --> E["Fallback ke LocalRegexParser (Offline)"]
    C -- Tidak --> E
    E --> F
    F -- "add_transactions" --> G["Kartu Konfirmasi 1-Tap (Inline Chips)"]
    G --> H["Simpan Atomik (Supabase / SQLite / Web) + Auto-Learn + Undo"]
    F -- "edit_transactions" --> I["EditCommandMatcher + EditConfirmCard (Pratinjau)"]
    I --> J["Update / Hapus Massal Atomik & Rekonsiliasi Saldo"]
    F -- "query_finance" --> K["FinanceQaService (Query & Evaluasi Keuangan)"]
    K --> L["Gelembung Jawaban Q&A Ringkas"]
```

---

<a id="mulai"></a>

## Cara Menjalankan Proyek (Development)

### Prasyarat
- Flutter SDK terpasang (dengan Dart SDK `^3.14.3`)
- Emulator Android, Simulator iOS, perangkat fisik, Windows Desktop, atau Chrome

### Quick Start (Mode Offline — Tanpa Backend)
```bash
git clone https://github.com/drianft/FinLog.git
cd FinLog
flutter pub get
flutter run
```

<details>
<summary><strong>Mode Full Cloud (Supabase Auth + Database) & Hybrid AI (Gemini Edge Function)</strong></summary>

1. Jalankan skema database di **SQL Editor** Supabase menggunakan file [`supabase/schema.sql`](supabase/schema.sql).
2. *(Opsional — untuk Hybrid AI Parser)* Deploy Edge Function `supabase/functions/parse-finance`:
   ```bash
   supabase login
   supabase link --project-ref <PROJECT_REF>
   supabase secrets set GEMINI_API_KEY=<YOUR_GEMINI_API_KEY>
   supabase functions deploy parse-finance
   ```
   *(Opsional: set secret `GEMINI_MODEL` jika ingin memakai model selain default.)*
3. Jalankan Flutter dengan `--dart-define`:
   ```bash
   flutter run \
     --dart-define=API_BASE_URL=https://<PROJECT_REF>.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=<YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY>
   ```

</details>

> [!IMPORTANT]
> **Keamanan API Key:** `GEMINI_API_KEY` tidak pernah disimpan di kode Dart/Flutter. Kunci hanya disimpan di environment secret Supabase Edge Function, dan konfigurasi Supabase diteruskan via `--dart-define`.

---

<a id="struktur"></a>

## Tech Stack & Struktur Proyek

| Lapisan | Teknologi |
| :--- | :--- |
| **UI & Framework** | Flutter (Material 3 / `material_ui`, Dart SDK `^3.14.3`) |
| **State Management** | `flutter_riverpod` (`AsyncNotifier`, `Notifier`, `Provider`) |
| **Cloud Backend & Auth** | `supabase_flutter` (Supabase Auth, PostgreSQL RLS, Edge Function Deno + Gemini API) |
| **Database Lokal (Offline)** | `sqflite` + `sqflite_common_ffi` (Desktop/Test) + `shared_preferences` (Web) |
| **Navigasi** | `go_router` (`StatefulShellRoute.indexedStack` — Beranda, Kalender, Ringkasan) |
| **Impor / Ekspor Data** | `excel` (`.xlsx`), parser `.csv`, `file_picker`, `share_plus`, `path_provider` |
| **Formatting & Networking** | `intl` (format Rupiah `Rp15.000` & tanggal `id_ID`), `dio` |

<details>
<summary><strong>Lihat Struktur Folder Proyek</strong></summary>

```text
.github/workflows/
├── build-android.yml   # CI/CD build & rilis FinLog-Android.apk
└── build-ios.yml       # CI/CD build & rilis FinLog-iOS-unsigned.ipa (macos-latest)

lib/
├── core/
│   ├── constants/      # SeedData dompet (Cash, Bank, E-Wallet), kategori default, & budget awal Rp0
│   ├── database/       # FinanceRepository, AppDatabase (SQLite), SupabaseFinanceRepository,
│   │                   # WebLocalFinanceRepository, dan database_initializer lintas platform
│   ├── models/         # Wallet, Category, TransactionModel, MerchantRule, BudgetSettings
│   ├── theme/          # AppTheme (Material 3 FinLog Teal) & AppIcons mapping
│   ├── utils/          # CurrencyFormatter, SafeSpendCalculator, dan BudgetEvaluator
│   └── widgets/        # FinLogLogo (CustomPainter vektor selaras icon launcher)
├── features/
│   ├── auth/           # SupabaseConfig, auth_providers, dan AuthScreen (Masuk/Daftar)
│   ├── dashboard/      # AppShell (3 tab), SplashScreen, HomeScreen, CalendarScreen,
│   │                   # SummaryScreen, SafeSpendCard, dan BudgetEvaluationCard
│   ├── insights/       # FinanceQaService (Q&A & evaluasi) dan QaBubbleCard
│   ├── parser/         # ParseResult/Models, LocalRegexParser (catat/tanya/edit), AiParserService
│   ├── transactions/   # Riverpod providers, ChatInputBar, TransactionConfirmCard,
│   │                   # EditCommandMatcher, EditConfirmCard, TransactionHistorySection
│   ├── transfer_data/  # ExcelFinanceService (.xlsx & .csv) dan ExcelTransferCard/Sheet
│   └── wallets/        # WalletCarousel & bottom sheet tambah/edit/hapus dompet
└── main.dart           # Entry point, inisialisasi DB/Supabase, SplashScreen, dan GoRouter

supabase/
├── schema.sql          # Skema tabel PostgreSQL & Row Level Security (RLS)
└── functions/
    └── parse-finance/  # Edge Function proxy Gemini API (index.ts & panduan deploy)

test/
├── budget_evaluator_test.dart   # Evaluasi budget bulanan & rekomendasi pengeluaran pokok
├── core_database_test.dart      # Formatter, SafeSpendCalculator (anti double-count), SQLite & Web repo
├── excel_transfer_test.dart     # Ekspor/impor .xlsx & .csv + deteksi kolom Transfer & Dompet Tujuan
├── parser_test.dart             # Skenario LocalRegexParser & fallback AiParserService
├── qa_and_autolearn_test.dart   # Query Q&A (termasuk kemarin) & auto-learn merchant_rules
└── widget_test.dart             # End-to-end UI: SplashScreen, chat, konfirmasi, Kalender, Ringkasan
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
| `test/core_database_test.dart` | Format Rupiah/tanggal, kalkulasi *Aman Jajan Hari Ini* (anti *double-count* tagihan tetap), seed otomatis, transaksi atomik + undo, SQLite & Web repository |
| `test/budget_evaluator_test.dart` | Evaluasi proporsi pemasukan, pengeluaran pokok/makan-minum, tagihan tetap, dan saran budget |
| `test/excel_transfer_test.dart` | Ekspor multi-sheet `.xlsx`, impor `.xlsx`/`.csv`, round-trip data, serta pemisahan kolom `Transfer` & `Dompet Tujuan` |
| `test/parser_test.dart` | Parsing nominal santai (`15rb`, `25k`, `1,5jt`, `1jt 250rb`), typo (`trasnfer`), multi-transaksi, transfer internal, Q&A, dan fallback `AiParserService` |
| `test/qa_and_autolearn_test.dart` | Eksekusi Q&A lokal (termasuk `"kemarin habis berapa?"`) dan override kategori dari aturan `merchant_rules` |
| `test/widget_test.dart` | Simulasi end-to-end UI: `SplashScreen` → input chat → konfirmasi 1-Tap → simpan & *Urungkan* → filter *Kemarin* → tab **Kalender** → tab **Ringkasan** |

---

<a id="faq"></a>

## FAQ Singkat

<details>
<summary><strong>Apakah FinLog bisa dipakai tanpa internet dan tanpa akun Supabase?</strong></summary>

Bisa. Selama `API_BASE_URL` & `SUPABASE_ANON_KEY` tidak diatur (atau perangkat sedang offline), FinLog otomatis menggunakan `LocalRegexParser` di perangkat dan menyimpan semua data secara lokal.

</details>

<details>
<summary><strong>Bagaimana cara melihat pengeluaran kemarin atau tanggal tertentu?</strong></summary>

Kamu bisa langsung membuka tab **Kalender** di navbar bawah untuk mengetuk tanggal mana pun, menggunakan chip filter **Kemarin / 7 Hari / Pilih Tanggal** di bagian Riwayat Beranda, atau langsung bertanya di kolom chat seperti `"kemarin habis berapa?"`.

</details>

<details>
<summary><strong>Bagaimana jika salah mencatat atau ingin mengubah transaksi yang sudah tersimpan?</strong></summary>

Begitu mengetuk **Simpan**, muncul snackbar **Urungkan** selama 2 detik. Kamu juga bisa mengetuk transaksi di daftar Riwayat atau Kalender untuk **Edit** / **Hapus**, atau mengetik perintah edit langsung di kolom chat (misalnya `"ubah jajan indomaret hari ini jadi 20rb"`).

</details>

<details>
<summary><strong>Bagaimana cara mengubah atau menghapus aturan auto-learn merchant?</strong></summary>

Buka tab **Ringkasan** di navigasi bawah, lalu gulir ke bagian **Aturan Merchant Otomatis** untuk melihat atau menghapus pola merchant yang sudah dipelajari.

</details>
