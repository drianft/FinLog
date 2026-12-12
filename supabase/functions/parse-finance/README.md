# FinLog AI Parser — Supabase Edge Function

Proxy aman untuk memanggil Gemini API tanpa menaruh API key di aplikasi Flutter.

## Deploy ke Supabase

```bash
supabase login
supabase link --project-ref <PROJECT_REF>
supabase secrets set GEMINI_API_KEY=<YOUR_GEMINI_API_KEY>
supabase functions deploy parse-finance
```

## Jalankan Flutter dengan Backend Proxy

```bash
flutter run \
  --dart-define=API_BASE_URL=https://<PROJECT_REF>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<YOUR_SUPABASE_ANON_KEY>
```

Jika `--dart-define=API_BASE_URL` tidak diisi (atau perangkat sedang offline), FinLog otomatis menggunakan `LocalRegexParser` 100% offline.
