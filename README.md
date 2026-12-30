# FurniCut

## Membuat APK tanpa komputer canggih
1. Buat repositori di github.com, unggah seluruh isi folder ini (termasuk `.github`).
2. Tab Actions > release > Run workflow. Hasilnya ada di Artifacts "apk".
3. Untuk tautan unduhan tetap: buat rilis dengan tag baru `v1.0.0`; APK muncul di halaman Releases.

Atau di komputer yang sudah terpasang Flutter: `bash build_apk.sh`.

## Memasang di Android
Unduh `app-release.apk` (universal), buka, lalu izinkan "Instal dari sumber tidak dikenal".

Catatan: APK ini ditandatangani dengan kunci debug. Cukup untuk uji coba, tidak bisa untuk Play Store.
Build berikutnya dari GitHub memakai kunci berbeda, sehingga aplikasi lama harus dihapus dulu (proyek tersimpan ikut hilang).
