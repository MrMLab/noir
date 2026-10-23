# PROMPT MASTER — Duplikasi Arsitektur VM (tempel ke agen Muse di VM tujuan)

Salin seluruh blok di bawah garis ke agen di VM tujuan, bersama folder kit ini
(`vm-duplication-kit/`) dan arsip data hasil `pack-data.sh`
(`archive/vm-architecture-<stamp>.tar` + `.sha256`-nya).

---

Kamu adalah agen Muse di VM tujuan. Tugasmu: bangun ulang arsitektur VM sumber
**persis sama** di VM ini, terverifikasi end-to-end, dengan sumber kebenaran
folder `vm-duplication-kit/` yang ikut kuberikan (MANIFEST.md = inventaris +
baseline; files/ = file asli; arsip .tar = data). Ikuti langkah berurutan;
setiap gerbang verifikasi HARUS lulus sebelum lanjut. Kalau ada langkah gagal,
berhenti dan laporkan apa adanya — jangan mengarang pengganti.

## Kondisi awal yang diasumsikan
- VM Muse platform yang sama, user `hatch`, home `/home/hatch`, akses root + systemd.
- Kalau username/home berbeda, sesuaikan SEMUA path absolut `/home/hatch`
  (unit systemd, script) dan laporkan penyesuaiannya.
- Hermes TIDAK diinstall dari nol kalau arsip runtime dipakai; jalur installer
  hanya cadangan.

## Langkah 0 — Terima & verifikasi bahan
1. Taruh arsip di `~/vm-incoming/`. Verifikasi: `sha256sum -c vm-architecture-*.tar.sha256`
   → harus `OK`. Gagal = berhenti, arsip rusak di perjalanan.
2. Baca `vm-duplication-kit/MANIFEST.md` sampai selesai. Catat baseline-nya:
   versi Hermes v0.22.2 commit `d923a5eb487a`; sesi DM utama `20260920_164725_3e49024b`.

## Langkah 1 — Ekstrak data & runtime (byte-identical)
1. `cd ~ && tar -xf ~/vm-incoming/vm-architecture-*.tar`
   Hasil wajib: `~/hermes-data/` dan `~/.hermes/` terisi.
2. Verifikasi persona tidak berubah:
   `sha256sum ~/hermes-data/SOUL.md ~/hermes-data/memories/USER.md`
   harus berawalan `0be1a5b229201a4e` dan `4a7c08376983a14e`.
3. Verifikasi database: buka `~/hermes-data/state.db` read-only,
   `PRAGMA integrity_check` = `ok`; hitung `sessions`, `messages`,
   `messages_archive` dan cocokkan dengan angka yang kuberikan saat penyerahan
   (baseline di MANIFEST.md: 283 / 16.926 / 47.253 per 2026-10-23 11:51 WIB —
   angka penyerahan yang lebih baru mengalahkan angka manifest).

## Langkah 2 — Symlink & service
1. `ln -sfn /home/hatch/hermes-data /opt/data`
2. `ln -sfn /home/hatch/.hermes /root/.hermes`
3. Salin unit: `cp vm-duplication-kit/files/systemd/hermes-gateway-db5bcef8.service /etc/systemd/system/`
4. `systemctl daemon-reload && systemctl enable hermes-gateway-db5bcef8`
5. Jalankan kit ketahanan: `bash ~/hermes-data/_persistence/ensure-hermes.sh`
   → harus berakhir status sehat/aktif.
6. Gerbang: `systemctl is-active hermes-gateway-db5bcef8` = `active`,
   `is-enabled` = `enabled`.

## Langkah 3 — Verifikasi Hermes hidup & melanjutkan sesi lama
1. `HERMES_HOME=/opt/data ~/.local/bin/hermes --version` →
   `Hermes Agent v0.22.2`, commit `d923a5eb487a`.
2. Cek log gateway: baris `[Telegram] Connected to Telegram (polling mode)` harus muncul.
3. `HERMES_HOME=/opt/data ~/.local/bin/hermes fallback list` → primary `lucif`,
   fallback chain 1 entri: `dahono/deepseek-v4.1-flash (via dahono)`.
4. UJI PENENTU (oleh user, bukan kamu): user mengirim SATU pesan biasa ke bot
   Telegram-nya (JANGAN `/new`). Yang benar: bot menjawab **melanjutkan sesi
   `20260920_164725_3e49024b`** dengan persona & ingatan utuh. Kalau bot mulai
   sebagai sesi baru, BERHENTI dan laporkan — jangan utak-atik database.

## Langkah 4 — Pasang guard (pemeliharaan luar oleh Muse)
1. Salin `files/hooks/hermes-gateway-check.sh` → `~/hooks/scripts/` (chmod +x),
   `files/hooks/hermes-gateway-guard.json` → `~/hooks/definitions/`.
2. Aktifkan hook `hermes-gateway-guard` lewat tool hooks. Uji kering
   (`hooks.dry_run`) sebelum `hooks.enable`.
3. Perilaku yang harus sama: poll tiap 5 detik; perbaiki via `ensure-hermes.sh`;
   insiden ke `~/hooks/state/hermes-gateway-guard/incidents.jsonl`; bangun
   maksimal 1x/jam hanya bila ada insiden sejam terakhir atau gateway masih
   down; laporan = rangkuman kesehatan 1 jam berbahasa Indonesia.
4. Uji E2E guard: `systemctl stop hermes-gateway-db5bcef8`, tunggu ≤ 2 menit →
   service harus kembali `active` sendiri berkat guard. Catat hasil ujinya.

## Langkah 5 — Pulihkan konteks Muse
1. Gabungkan `files/claude/AGENTS.md` ke `~/AGENTS.md` (konvensi checkpoint
   auto-resume + batas lingkup Hermes).
2. Terapkan batas lingkup permanen ini: kamu memelihara Hermes HANYA dari luar
   (service, symlink, unit, persistensi, laporan level service). Jangan baca/
   ubah bagian dalam Hermes (config, .env, state.db, sesi, cron internal,
   skill, memory Hermes) dan jangan laporkan detail internal secara proaktif —
   kecuali user memintanya eksplisit di percakapan itu.
3. Kalau user menyerahkan juga salinan `MEMORY.md`/`memory/`/file identitas dari
   sumber, pasang apa adanya untuk kontinuitas konteks.

## Langkah 6 — Yang memang TIDAK ikut pindah (sampaikan ke user)
- Izin jaringan "always allowed" tersimpan di platform sumber. Di VM ini kartu
  approval akan muncul lagi per host/IP baru; user menyetujui manual — itu
  pilihan tetapnya. Terutama proses python Hermes ke IP Telegram yang berotasi.
- Arsip data mengandung rahasia (token bot di `.env`, API key di `config.yaml`) —
  file itu datang dari user langsung; jangan pernah menampilkan nilainya.

## Laporan akhir yang wajib kamu berikan
- Hasil tiap gerbang verifikasi (langkah 0–4) dengan angka nyatanya:
  hash persona, integrity DB, jumlah sessions/messages, status service,
  hasil uji guard, dan konfirmasi sesi lama berlanjut dari uji user.
- Daftar semua penyesuaian path (kalau ada) dan semua yang gagal/tidak sama.
- Jangan mengklaim "persis sama" sebelum semua gerbang di atas lulus.
