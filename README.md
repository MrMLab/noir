# Kit Duplikasi Arsitektur VM

Paket untuk membangun ulang arsitektur VM ini di VM Muse lain, persis sama,
terverifikasi. Dibuat 2026-10-23 dari kondisi live VM sumber.

## Isi

| Berkas | Fungsi |
|---|---|
| `PROMPT.md` | Prompt master — tempel ke agen di VM tujuan beserta folder ini + arsip data |
| `MANIFEST.md` | Inventaris arsitektur + baseline verifikasi (versi, hash, hitungan, batas lingkup) |
| `MANIFEST.sha256` | Hash semua file kit — cek integritas salinan kit ini |
| `pack-data.sh` | Script pengepak data di VM sumber → `archive/vm-architecture-<stamp>.tar` + `.sha256` |
| `archive/` | Hasil pack-data.sh (arsip data ±5,7 GB, berisi rahasia — jaga seperti kredensial) |
| `files/systemd/hermes-gateway-db5bcef8.service` | Unit systemd gateway (identik dengan yang live & backup persistensi) |
| `files/persistence/ensure-hermes.sh` | Script bangun-ulang symlink+unit+service (idempotent) |
| `files/hooks/hermes-gateway-check.sh` + `.json` | Guard Hermes sisi Muse (poll 5 dtk, laporan per jam) |
| `files/claude/AGENTS.md` | Konvensi kerja Muse di sumber (checkpoint auto-resume, batas lingkup Hermes) |

## Urutan pakai

1. **Di VM sumber:** untuk snapshot paling konsisten, hentikan gateway sebentar,
   jalankan `./pack-data.sh`, nyalakan lagi gateway.
   (`systemctl stop hermes-gateway-db5bcef8` → pack → `systemctl start hermes-gateway-db5bcef8`)
2. **Pindahkan** ke VM tujuan: seluruh folder kit ini **dan** file `.tar` + `.sha256`
   dari `archive/` — lewat jalur aman milikmu (arsip mengandung token bot & API key
   di dalam data Hermes).
3. **Di VM tujuan:** buka sesi agen Muse baru, serahkan folder kit + arsip,
   lalu tempel isi `PROMPT.md` (blok di bawah garis) sebagai instruksinya.
4. Sediakan diri untuk dua momen: persetujuan kartu jaringan yang muncul lagi
   di tujuan (approval platform tidak ikut pindah), dan uji penentu — satu pesan
   biasa ke bot Telegram (jangan `/new`) untuk membuktikan sesi lama berlanjut.

## Yang TIDAK diduplikasi kit ini (by design)

- Komponen platform Muse (runtime, browser, proxy) — datang dari image VM tujuan.
- Izin "always allowed" per host — persetujuan platform, harus dibangun lagi manual.
- Folder konteks Muse (`~/MEMORY.md`, `~/memory/`, identitas) — salin terpisah
  bila ingin kontinuitas sisi Muse juga; PROMPT.md langkah 5 menampungnya.
