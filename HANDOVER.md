# HANDOVER — Angka Penyerahan Aktual (mengalahkan baseline MANIFEST.md)

Arsip yang diserahkan bersama kit ini dibuat dari VM sumber dalam keadaan LIVE
(gateway sengaja TIDAK dimatikan, atas keputusan user). Angka di bawah diukur
dari DALAM arsip (ekstrak + verifikasi), jadi inilah baseline yang harus
dicocokkan agen tujuan — bukan angka MANIFEST.md.

| Item | Nilai |
|---|---|
| Nama arsip | `vm-architecture-20261023-115921.tar` |
| Ukuran | 5,5 GB, 167.637 entri (hermes-data 79.461 + .hermes 88.176) |
| sha256 arsip | `e261cfa96a465b893364ae5ec5377b94f8fcdbd2f438d095d5b5cf20c90c6d47` |
| state.db di dalam arsip | integrity `ok` |
| sessions | **284** |
| messages | **16.981** |
| messages_archive | **47.253** |
| SOUL.md di dalam arsip | sha256 berawalan `0be1a5b229201a4e` (cocok) |
| Mode pack | LIVE — file socket runtime (gateway.sock, Chromium SingletonSocket, dll.) terlewati oleh tar; itu file sesaat yang dibuat ulang sendiri oleh Hermes saat jalan, bukan data |
| Waktu pack | 2026-10-23 11:59–12:02 WIB |

Catatan sesi: sesi DM Telegram utama tetap `20260920_164725_3e49024b`.
Hitungan di VM tujuan setelah ekstrak HARUS sama persis dengan tabel ini.

## Distribusi terkompresi (yang dikirim lewat chat)

| Item | Nilai |
|---|---|
| Format | zstd level 7 → `vm-architecture-20261023-115921.tar.zst` |
| Ukuran terkompresi | 1,9 GB (dari 5,5 GB) |
| sha256 .zst | `63426e94911c97ee808e64073a792795b2f4fc427ca43aa0731c21435796e2fc` |
| Potongan | **21 part** × maks 95 MB: `...tar.zst.part-00` s/d `part-20` |
| Uji gabung | SUDAH diverifikasi di sumber: gabungan part = sha256 persis sama |

Cara rakit di VM tujuan:
```bash
cat vm-architecture-20261023-115921.tar.zst.part-* > vm-architecture-20261023-115921.tar.zst
sha256sum -c vm-architecture-20261023-115921.tar.zst.sha256   # harus OK
zstd -d vm-architecture-20261023-115921.tar.zst                # jadi .tar
sha256sum -c vm-architecture-20261023-115921.tar.sha256         # hash isi: e261cfa9... harus OK
```
Setelah itu ikuti PROMPT.md mulai Langkah 1.
