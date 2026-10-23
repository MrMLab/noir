# MANIFEST — Arsitektur VM Sumber (baseline 2026-10-23 11:51 WIB)

Semua nilai di bawah diukur langsung dari VM sumber saat paket ini dibuat.
Nilai yang berubah seiring waktu ditandai [LIVE] — hitung ulang di hari pemindahan
dan pakai angka terbaru sebagai baseline verifikasi di VM tujuan.

## 1. Hermes Agent (aplikasi utama user)

| Item | Nilai |
|---|---|
| Versi | Hermes Agent **v0.22.2** (2026.9.24), stable |
| Commit | `d923a5eb487a` |
| Dir install (runtime) | `~/.hermes/hermes-agent` (total `~/.hermes` ≈ 2,6 GB) |
| Binary | `~/.local/bin/hermes` |
| Python runtime Hermes | 3.14.7 (bundel Hermes, di `~/.hermes/tools/`) |
| Data live (HERMES_HOME) | `~/hermes-data/` (≈ 3,1 GB) via symlink `/opt/data -> /home/hatch/hermes-data` |
| Symlink asuransi | `/root/.hermes -> /home/hatch/.hermes` |
| Bot Telegram | terhubung mode polling (token di `hermes-data/.env`, TIDAK disertakan di kit ini — ikut di dalam arsip data) |

### Service systemd
- Unit: `hermes-gateway-db5bcef8.service` di `/etc/systemd/system/`, **enabled**, `Restart=always` (RestartSec=5)
- `HERMES_HOME=/opt/data`, WorkingDirectory `/opt/data`
- File unit persis ada di `files/systemd/` (sha256 cocok dengan unit live saat packaging)

### Persistence kit (di dalam data, ikut terarsip)
- `~/hermes-data/_persistence/ensure-hermes.sh` — idempotent: bikin ulang symlink `/opt/data` + `/root/.hermes`, reinstall unit dari backup, enable+start service; log ke `ensure.log`; salinannya juga ada di `files/persistence/`
- `~/hermes-data/_persistence/hermes-gateway-db5bcef8.service` — backup unit
- Konteks: overlay VM ter-reset tiap replacement (± tiap 1–2 jam); yang persisten hanya home. Karena itu unit + symlink harus bisa dibangun ulang — itulah fungsi kit ini dan guard di bawah.

### Konfigurasi provider (di `hermes-data/config.yaml`, ikut arsip data — nilainya rahasia)
- Primary: provider `lucif` (base `https://lucif.ai/v1`), model default `lucif`; model lain: `lucif-claude`
- Fallback (ditambahkan 2026-10-21 pasca diagnosis): `fallback_providers: [{provider: dahono, model: dahono/deepseek-v4.1-flash}]`, base `https://gateway.dahono.com/v1`
- `providers.dahono.request_timeout_seconds: 180`

### Baseline data [LIVE — ukur ulang saat memindahkan]
- state.db integrity: `ok`
- sessions: **283**, messages: **16.926**, messages_archive: **47.253** (per 2026-10-23 11:51 WIB; bertambah terus selama sumber aktif)
- sha256 `~/hermes-data/SOUL.md`: `0be1a5b229201a4e…` (stabil sejak migrasi)
- sha256 `~/hermes-data/memories/USER.md`: `4a7c08376983a14e…` (stabil)
- sha256 `~/hermes-data/memories/MEMORY.md`: `19eabcbc7531412e…` (BERUBAH seiring Hermes menulis ingatannya — yang benar: hash hasil pack terakhir)
- Sesi DM Telegram utama yang HARUS berlanjut (bukan sesi baru): `20260920_164725_3e49024b`

## 2. Guard Hermes (sisi Muse — pemeliharaan dari luar)

- Hook: `hermes-gateway-guard` — script `~/hooks/scripts/hermes-gateway-check.sh` (di kit: `files/hooks/`), definisi `~/hooks/definitions/hermes-gateway-guard.json` (di kit: `files/hooks/`)
- Perilaku: poll `systemctl is-active` tiap **5 detik** (shell murni, 0 token); kalau down → jalankan `ensure-hermes.sh`; insiden dicatat senyap ke `~/hooks/state/hermes-gateway-guard/incidents.jsonl`; agen dibangunkan **maksimal 1x/jam**, hanya jika ada insiden sejam terakhir atau gateway masih down, untuk mengirim rangkuman kesehatan 1 jam dalam Bahasa Indonesia
- Batas lingkup (ditetapkan user 2026-10-20): Muse memelihara Hermes HANYA dari luar (service/symlink/unit/persistensi). Bagian dalam Hermes milik user, kecuali user minta eksplisit di percakapan itu.

## 3. Sisi Muse

- `~/AGENTS.md` — konvensi kerja (di kit: `files/claude/AGENTS.md`), termasuk sistem checkpoint auto-resume (`/opt/data/scripts/resume_state.py`, file-nya di dalam data Hermes — ikut arsip) dan batas lingkup Hermes di atas.
- Memori Muse (`~/MEMORY.md`, `~/memory/`) — konteks relasi & riwayat kerja; salin juga agar agen di tujuan paham konteks (file ini TIDAK masuk pack-data.sh; salin folder `~/memory` + file `~/MEMORY.md`, `~/SOUL.md`, `~/IDENTITY.md`, `~/USER.md`, `~/PROACTIVE_PREFERENCES.md` secara terpisah bila ingin kontinuitas penuh sisi Muse).

## 4. Disediakan platform (BUKAN file — tidak bisa diduplikasi dari kit ini)

- Runtime Muse (`hatch`), `muse-hop-proxy`, Chromium `muse-browser` (Restart=always; user memutuskan membiarkannya apa adanya), Xvfb, systemd-journald.
- VM tujuan diasumsikan VM Muse yang sama platformnya, user `hatch`, home `/home/hatch`. Kalau username/home beda, semua path absolut `/home/hatch` di unit & script WAJIB disesuaikan.
- **Izin jaringan (approvals) tidak ikut pindah**: grant "always allowed" per host+program tersimpan di platform sumber. Di tujuan, kartu approval akan muncul lagi per host/IP baru dan user menyetujui manual (itu pilihan tetap user). Khususnya proses python Hermes ke IP-IP Telegram yang berotasi.
- Identitas VM, alamat IP, dan kredensial platform tidak ikut.
