# Jurnal Absensi Mahasiswa

> **UAS Pemrograman Multi Platform Lanjutan (IT312)**, upgrade dari project UTS
> Fakultas Teknologi Informasi, Institut Sains dan Bisnis Atma Luhur Pangkalpinang
> Dosen Koordinator: Rezky Yuranda, M.Kom | Kelompok: **TA5J**

Aplikasi Flutter untuk mencatat absensi mahasiswa (tema **6. Jurnal Absensi/Kelas**). Aplikasi ini memakai Firebase Auth, Cloud Firestore, Provider, dan REST API Dio.

Ciri khasnya meniru buku absensi kertas. Setiap status kehadiran diberi **cap** (Hadir, Sakit, Izin, Alpa). Cap yang dipilih "ditekan" dengan animasi: warnanya berubah, bingkainya menebal, dan posisinya sedikit miring seperti stempel sungguhan. Badge di kartu jurnal memakai gaya cap yang sama, dan ikon aplikasinya adalah halaman jurnal yang dicap centang.

---

## 👥 Anggota Kelompok & Pembagian Peran

| No | Nama Mahasiswa | NIM | Peran UTS | Tambahan UAS |
|---|---|---|---|---|
| 1 | **Sandi Kurniawan** | **2411500011** | `main.dart` + `models/` | Identitas aplikasi, ikon, signing, build APK release, unit test model |
| 2 | **Hafizh Risqullah Iskandarsyah** | **2411500014** | `providers/` | Provider bisa diuji (injeksi service), `stopListening` saat logout, `ApiProvider`, unit test provider |
| 3 | **Rezaldi Pratama** | **2411500005** | `screens/` | Animasi cap (implicit), splash (explicit) dan Hero, perbaikan layar, widget test |
| 4 | **Anugrah Akbar** | **2411500039** | `services/` + `theme/` | Platform Channel Kotlin (Toast, getar, baterai), `native_service.dart`, unit test channel |

---

## 🚀 Fitur Aplikasi

### Fitur UTS (tetap berjalan)

**1. Firebase Authentication**
- Register, login, dan logout (email & password).
- Auth gating reaktif memakai `Stream<User?>` (`authStateChanges()`).
- Pesan error berbahasa Indonesia.

**2. Cloud Firestore CRUD Realtime**
- Collection `journals` dengan field `{nim, status, note, createdAt}` (`createdAt` bertipe `Timestamp`).
- Create, Read (`snapshots()` realtime dan `get()` sekali ambil), Update, dan Delete dengan dialog konfirmasi.
- Tanpa `orderBy()` di query Firestore. Pengurutan (terbaru di atas), filter status, dan pencarian dilakukan di sisi client (Dart).

**3. MultiProvider & ViewState**
- 3 `ChangeNotifier` di `main.dart`: `AuthProvider`, `JournalProvider` (Firestore), `ApiProvider` (Dio).
- `ViewState`: `initial`, `loading`, `loaded`, `empty`, `error`.
- Subscription stream dibatalkan di `dispose()` dan saat logout.

**4. REST API Dio (read-only)**
- Data mahasiswa dari Reqres (`https://reqres.in/api/users`) dengan header `x-api-key`.
- Timeout koneksi dan terima data masing-masing 10 detik.
- Loading spinner, empty state, dan error dengan tombol *Retry*.

**5. Navigasi 4 Layar**

| Layar | Berkas | Fungsi |
|---|---|---|
| 1. Login/Register | `login_screen.dart` | Autentikasi dengan toggle masuk/daftar |
| 2. Home CRUD | `home_screen.dart` | Statistik kehadiran, pencarian, filter status, daftar jurnal, tambah/edit/hapus |
| 3. List API | `user_list_screen.dart` | Daftar mahasiswa dari API, juga dipakai sebagai *picker* NIM |
| 4. Detail API | `user_detail_screen.dart` | Profil mahasiswa, catat absensi cepat, riwayat absensi dari Firestore |

### Fitur baru UAS

**6. Animasi (2 kategori berbeda, Materi P12)**

| Animasi | Kategori | Letak | Alasan dipilih |
|---|---|---|---|
| `AnimationController` + `Interval` | Explicit | Splash screen (`screens/splash_screen.dart`, logo di `widgets/journal_mark.dart`) | Urutan beberapa langkah harus sinkron: tetes tinta jatuh, melebar menjadi kotak ikon, halaman jurnal muncul, cap centang ditekan, lalu nama aplikasi muncul huruf demi huruf (1,4 detik). Pola P12 dipakai utuh: `SingleTickerProviderStateMixin`, controller dibuat di `initState`, `forward()`, dibuang di `dispose()`. Splash juga menunggu status login dari Firebase, jadi pengguna yang sudah login tidak lagi melihat layar Login berkedip. |
| `Hero` | Shared element | Avatar mahasiswa: Daftar API → Detail (tag `avatar_<id>`) | Foto "terbang" ke halaman Detail, jadi pengguna tahu sedang membuka profil orang yang sama. Di mode *picker* Hero tidak dipasang karena tidak ada halaman Detail. |

**Perbaikan UI/UX Home**

| Bagian | Sebelumnya | Sekarang |
|---|---|---|
| Statistik | Lima angka kecil berjajar | Rekap kehadiran: persentase hadir, bar proporsi warna tiap status, tanggal hari ini |
| Daftar jurnal | Satu daftar panjang | Dikelompokkan per hari ("Hari ini", "Kemarin", tanggal) seperti halaman buku absensi; kartu cukup menampilkan jam |
| Filter | Chip biru tanpa angka | Chip memakai warna tinta statusnya dan menampilkan jumlah |
| Cap di kartu | Teks status | Ikon + teks, sama dengan cap di form |
| Tombol tambah | Ikon `+` | Tombol "Catat Absensi" (lebih jelas fungsinya) |
| Data kosong | Ikon umum | Logo halaman jurnal tanpa cap: "Halaman jurnal masih kosong" |
| Filter tanpa hasil | Teks saja | Tombol "Tampilkan semua" untuk mengembalikan filter |
| SnackBar | Menempel di bawah, menggeser tombol | Mengambang, sudut membulat |

**7. Platform Channel (Materi P10)**
- Channel `com.teamsarh.jurnalabsensi/native` antara `lib/services/native_service.dart` dan `MainActivity.kt`.
- `showToast`: Toast native saat absensi tersimpan atau diperbarui.
- `vibrate`: getar singkat setelah Toast tampil.
- `getBatteryLevel`: tombol baterai di Home. Jika baterai ≤ 20%, aplikasi menyarankan mengisi daya sebelum mencatat satu kelas.
- Di web atau Windows channel tidak dipanggil, dan aplikasi memakai SnackBar sebagai cadangan.

**8. Testing (Materi P09): 32 test, semua lulus**

| Berkas | Jenis | Isi |
|---|---|---|
| `test/unit/models_test.dart` | Unit | `UserModel.fromJson`, NIM simulasi, `JournalModel.fromMap`, format tanggal, warna badge |
| `test/unit/providers_test.dart` | Unit | Stream → `ViewState`, urutan, filter, pencarian, statistik, error, `stopListening`, `refreshOnce`, `ApiProvider`, pesan error Auth |
| `test/unit/native_service_test.dart` | Unit | Argumen MethodChannel, hasil baterai/getar, `PlatformException`, platform non-Android |
| `test/widget/login_screen_test.dart` | Widget | Form tampil, validasi kosong, format email, toggle daftar |
| `test/widget/home_screen_test.dart` | Widget | Sesi pertemuan, statistik 4 status, filter tanpa hasil lalu "Tampilkan semua", tampilan data kosong |
| `test/widget/splash_screen_test.dart` | Widget | Animasi selesai dalam 1,4 detik dan semua huruf tampil, mode tanpa animasi, `SplashGate` menunggu status login, batas waktu 4 detik |
| `test/widget/status_stamp_selector_test.dart` | Widget | Tap tombol status mengganti pilihan status aktif |

Provider dan service menerima versi palsu lewat constructor, sehingga test berjalan tanpa Firebase dan tanpa internet.

**9. Build & identitas aplikasi (Materi P11)**

| Item | Nilai |
|---|---|
| `applicationId` / `namespace` / package `MainActivity.kt` | `com.teamsarh.jurnalabsensi` |
| Nama aplikasi (`android:label`) | Jurnal Absensi |
| Versi | `1.1.0+2` |
| Ikon | Custom (`assets/icon/icon.png`): halaman jurnal bergaris yang dicap centang, di atas kotak gradasi biru. Dipasang dengan `flutter_launcher_icons`, adaptive icon latar `#2962FF` |
| Splash bawaan Android | Latar polos `#F7F9FC` (sama dengan splash Flutter). Di Android 12+ ikon sistem dibuat transparan supaya tidak ada logo yang muncul lalu hilang sebelum animasi dimulai |
| Signing | Keystore release lewat `android/key.properties` (tidak di-commit) |

**10. Perbaikan dari UTS**
- Memilih mahasiswa saat **edit** tidak lagi membuat data ganda. Daftar API dibuka di atas dialog, jadi status dan catatan tetap ada.
- Tombol "Coba Lagi" membuka ulang Stream yang berhenti karena error.
- Tarik layar Home ke bawah untuk mengambil data sekali lewat `get()`.
- Logout menghentikan Stream dan mengosongkan data serta filter akun sebelumnya.
- Kotak pencarian NIM/catatan di Home.
- NIM divalidasi (6-12 digit angka).
- Dialog absensi di layar Detail bisa digulir dan controller teks di-dispose.
- Mode debug di Windows tidak lagi gagal karena `setSettings` hanya dipanggil di Android/iOS.
- Warna status disatukan di `AppTheme`, kode yang tidak terpakai dihapus.

---

## 📸 Screenshot (UAS)

Diambil langsung dari APK release di perangkat Android.

| Splash | Login | Home (Absensi Kelas) | Tambah Absensi |
|---|---|---|---|
| <img src="docs/screenshots/1_splash.jpg" width="180" alt="Splash" /> | <img src="docs/screenshots/2_login.jpg" width="180" alt="Login" /> | <img src="docs/screenshots/3_home.jpg" width="180" alt="Home Absensi Kelas" /> | <img src="docs/screenshots/4_form.jpg" width="180" alt="Form Tambah Absensi" /> |

| Buat Sesi Pertemuan | Daftar Mahasiswa (API) | Pilih Mahasiswa (Picker) | Konfirmasi Logout |
|---|---|---|---|
| <img src="docs/screenshots/5_sesi.jpg" width="180" alt="Buat Sesi Pertemuan" /> | <img src="docs/screenshots/6_mahasiswa.jpg" width="180" alt="Daftar Mahasiswa API" /> | <img src="docs/screenshots/7_picker.jpg" width="180" alt="Pilih Mahasiswa" /> | <img src="docs/screenshots/8_logout.jpg" width="180" alt="Konfirmasi Logout" /> |

### Screenshot UTS (sebelum upgrade)


| Login | Register | Home | List Mahasiswa |
|---|---|---|---|
| <img width="2880" height="1800" alt="Login" src="https://github.com/user-attachments/assets/2e0ffc8d-2a14-4cf8-8500-65e311e2ad44" /> | <img width="2880" height="1800" alt="Buat Akun" src="https://github.com/user-attachments/assets/06d5ebfe-dc22-42a7-a54f-d759503cf27f" /> | <img width="2880" height="1800" alt="Home" src="https://github.com/user-attachments/assets/b675a144-ca56-4581-893b-986332241ed0" /> | <img width="2880" height="1800" alt="Daftar Mahasiswa" src="https://github.com/user-attachments/assets/a972d168-b7ec-4709-9b77-6f76291f744f" /> |

| Creat | Edit | Delete |
|---|---|---|
| <img width="2880" height="1800" alt="Creat Data" src="https://github.com/user-attachments/assets/5149970c-558a-4c38-a04f-7befc720f9a0" /> | <img width="2880" height="1800" alt="Edit Data" src="https://github.com/user-attachments/assets/7785976a-f717-427f-a1e8-623cd90ed442" /> | <img width="2880" height="1800" alt="Delete Data" src="https://github.com/user-attachments/assets/5fbb722a-6797-447f-b0da-53cd87074379" /> |

---

## 🛠️ Cara Menjalankan Aplikasi

Prasyarat: Flutter **3.47** atau lebih baru (Dart **3.13**), Java 17+, dan koneksi internet.

```bash
# 1. Unduh dependensi
flutter pub get

# 2. Hubungkan ke Firebase (wajib jika memakai project Firebase sendiri)
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
flutterfire configure --project=absensiprojek --platforms=android,web,windows
#    Dosen atau penguji dengan project Firebase sendiri: jalankan
#    `flutterfire configure` tanpa --project, lalu pilih project-nya.

# 3. Cek kualitas kode dan test
flutter analyze
flutter test

# 4. Jalankan aplikasi (HP Android atau emulator)
flutter run

# 5. Build APK release lalu pasang ke HP
flutter build apk --release
flutter install --release
```

> `lib/firebase_options.dart` sudah disertakan di repositori dan **tidak masuk `.gitignore`**, jadi aplikasi bisa langsung dijalankan dengan project `absensiprojek`. `flutterfire configure` menulis ulang file ini jika project Firebase diganti.

Pastikan **Email/Password** sudah aktif di Firebase Console → Authentication → Sign-in method, dan Firestore sudah dibuat.

**Build release tanpa keystore.** Jika `android/key.properties` atau file `.jks` yang ditunjuknya tidak ada, build release memakai debug key supaya tetap bisa dicoba. Cara membuat keystore ada di Materi P11. Jangan pernah commit `key.properties` atau `*.jks`.

**Masalah build di Windows.** Jika Gradle menampilkan "Unable to establish loopback connection", jalankan ini dulu di PowerShell:

```powershell
$env:JAVA_TOOL_OPTIONS = "-Djdk.net.unixdomain.tmpdir=C:/Users/Public -Djava.io.tmpdir=C:/Users/Public"
```

---

## 🔗 Presentasi & Video

- 🎓 **UAS** : Presentasi langsung di kelas
- 📁 **UTS** : [Link Video UTS](https://drive.google.com/drive/folders/17JrUx3zqubZNeFm8PP4xlk9Lfozna0XS?usp=sharing)
