# MyPortfolio Mobile

[![CI](https://github.com/depadangkall/portofolio_mobile/actions/workflows/main.yaml/badge.svg)](https://github.com/depadangkall/portofolio_mobile/actions/workflows/main.yaml)

Aplikasi Flutter portofolio pribadi **I Gede Devadatta** (2506622481, PBP A). Aplikasi ini terhubung ke backend Django REST Framework milik saya: daftar **Skills** dan **Experiences** bisa dilihat tanpa login, sedangkan menambah (dan menghapus skill) butuh login dengan token. Ada juga formulir Tambah Edukasi (lokal) dengan validasi dan dialog ringkasan.

- Repositori backend Django: https://github.com/depadangkall/myportofolio
- Backend yang di-deploy: https://i-gede57-myportofolio.pws.cs.ui.ac.id

## Cara Menjalankan

### 1. Backend Django

```bash
git clone https://github.com/depadangkall/myportofolio.git
cd myportofolio
pip install -r requirements.txt
python manage.py migrate            # termasuk tabel authtoken_token
python manage.py createsuperuser    # akun untuk login dari aplikasi
python manage.py runserver
```

| Metode | Endpoint | Autentikasi |
|---|---|---|
| `GET` | `/api/v1/skills/` | Publik |
| `POST` | `/api/v1/skills/` | `Authorization: Token <key>` (superuser) |
| `DELETE` | `/api/v1/skills/<id>/` | `Authorization: Token <key>` (superuser) |
| `GET` / `POST` | `/api/v1/experiences/` | Publik / Token (superuser) |
| `POST` | `/api/v1/auth/token/` | Publik (username + password → token) |
| `POST` | `/api/v1/auth/logout/` | Token (mencabut token, `204`) |

### 2. Aplikasi Flutter

```bash
git clone https://github.com/depadangkall/portofolio_mobile.git
cd portofolio_mobile
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # wajib: membuat *.g.dart

flutter run                                                             # emulator Android → http://10.0.2.2:8000
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000  # Chrome
flutter run --dart-define=API_BASE_URL=https://i-gede57-myportofolio.pws.cs.ui.ac.id  # backend deploy
```

`API_BASE_URL` dibaca di `lib/config.dart` lewat `String.fromEnvironment`; default-nya `http://10.0.2.2:8000`. File `*.g.dart` tidak di-commit, jadi `build_runner` harus dijalankan ulang setiap kali model di `lib/models/` berubah.

### 3. Cek kualitas kode

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test          # API di-mock dengan MockClient, tidak butuh server
```

### 4. Uji end-to-end

1. Buka **Lihat Skill** tanpa login → daftar muncul. Ketuk item → detail.
2. Ketuk **Tambah Skill** → diarahkan ke Login → setelah login, form terbuka. Simpan → dialog sukses → **Lihat Daftar** menampilkan skill baru (cek juga di halaman `/skills/` web Django).
3. Uji 401: login di aplikasi, hapus token di Django Admin (*Auth Token → Tokens*), lalu simpan form. Aplikasi menghapus sesi dan membuka halaman Login lagi.
4. Logout lewat drawer atau kartu **Logout**.

### CI/CD

`.github/workflows/main.yaml` menjalankan job `build` (very_good_workflows: `build_runner`, format, analyze, test + coverage) lalu `build_apk` yang mengunggah artefak `app-release-apk`. Set repository variable `API_BASE_URL` di GitHub agar APK mengarah ke backend yang di-deploy; jika tidak diset, APK memakai `http://10.0.2.2:8000`.

## Progres Mingguan

| Tugas | Isi |
|---|---|
| Tugas 7 | Setup proyek Flutter (`menu.dart`, `MyHomePage`, `InfoCard`, `ItemCard`); warna unik per tombol (`ItemHomepage.color`); widget & model dipisah ke `lib/widgets/` & `lib/models/`; widget test |
| Tugas 8 | `LeftDrawer` dan navigasi antarhalaman; `EducationFormPage` (`lib/screens/education_form.dart`): institusi, jenjang, jurusan, tanggal mulai/selesai (`showDatePicker`), IPK; validasi kosong/spasi, panjang maks, rentang IPK, urutan tanggal; dialog ringkasan; kartu **Tambah Edukasi** + opsi **Add Education** di drawer; halaman utama bisa di-scroll; widget test |
| Tugas 9 | Integrasi backend DRF dengan token auth (`ApiClient`, `AuthState`, `MultiProvider`, `LoginScreen`, `ensureLoggedIn`); integrasi **Skills** (`/api/v1/skills/` dari Tugas 6): model `Skill` (`json_serializable`), `SkillListScreen` (loading/error + Retry/empty, pull-to-refresh), `SkillDetailScreen` (semua field + hapus), `SkillFormPage` (POST dengan token, penanganan 400/401/403); kartu & opsi drawer baru; unit test `ApiClient` + widget test; GitHub Actions CI/CD + badge |

## Pertanyaan Reflektif

### Tugas 7

1. **Widget tree dan hubungan parent-child**

   Di Flutter, seluruh tampilan disusun dari widget, dan widget-widget itu tersusun bertingkat membentuk pohon (*widget tree*). Setiap widget bisa punya satu anak (`child`) atau banyak anak (`children`). Widget induk (*parent*) menentukan konteks bagi anaknya: posisi, batas ukuran (*constraints*), tema, dan data yang diwariskan. Prinsip layout Flutter adalah *"constraints go down, sizes go up, parent sets position"*: induk memberi batas ukuran ke anak, anak memilih ukurannya dalam batas itu, lalu induk menempatkan anak.

   Di aplikasi ini pohonnya kira-kira: `MyApp` → `MaterialApp` → `MyHomePage` → `Scaffold` → (`AppBar`, `Padding` → `Column` → (`Row` → 3× `InfoCard`, `GridView` → 3× `ItemCard`)). Contohnya, `GridView.count` (induk) membagi ruang menjadi 3 kolom, dan setiap `ItemCard` (anak) mengisi satu sel.

2. **Widget yang digunakan beserta fungsinya**

   | Widget | Fungsi |
   |---|---|
   | `MaterialApp` | Root aplikasi; mengatur judul, tema, dan halaman awal (`home`) |
   | `ThemeData` / `ColorScheme.fromSeed` | Mendefinisikan tema dan skema warna aplikasi *(objek konfigurasi, bukan widget)* |
   | `StatelessWidget` | Kelas dasar untuk `MyApp`, `MyHomePage`, `InfoCard`, dan `ItemCard` |
   | `Scaffold` | Kerangka halaman Material: menyediakan slot `appBar` dan `body`, serta tempat SnackBar muncul |
   | `AppBar` | Bilah judul di bagian atas berisi teks "MyPortfolio" |
   | `Text` | Menampilkan teks (judul, isi kartu, nama tombol) |
   | `Padding` | Memberi jarak di sekeliling widget anaknya |
   | `Column` | Menyusun anak-anaknya secara vertikal |
   | `Row` | Menyusun tiga `InfoCard` secara horizontal |
   | `SizedBox` | Memberi jarak kosong dengan ukuran tetap |
   | `Center` | Menempatkan anak di tengah |
   | `Card` | Kotak bergaya Material dengan bayangan (`elevation`), dipakai `InfoCard` |
   | `Container` | Mengatur lebar dan padding isi kartu |
   | `GridView.count` | Menyusun `ItemCard` dalam grid 3 kolom |
   | `Material` | Memberi warna latar (`item.color`) dan sudut membulat pada `ItemCard`, sekaligus jadi permukaan efek ripple |
   | `InkWell` | Membuat area bisa ditekan (`onTap`) dengan efek ripple |
   | `Icon` | Menampilkan ikon tombol (`Icons.folder`, `Icons.add_circle`, `Icons.logout`) |
   | `ScaffoldMessenger` | Mengelola tampilan SnackBar di dalam `Scaffold` |
   | `SnackBar` | Pesan singkat di bawah layar saat tombol ditekan |

3. **Fungsi `MaterialApp` dan alasan dijadikan root widget**

   `MaterialApp` adalah widget pembungkus aplikasi bergaya Material Design. Widget ini menyiapkan banyak hal yang dibutuhkan widget di bawahnya: tema (`ThemeData`) yang bisa diakses lewat `Theme.of(context)`, sistem navigasi (`Navigator` dan routes), lokalisasi, arah teks, `MediaQuery`, dan `ScaffoldMessenger` untuk SnackBar. Karena semua layanan ini disediakan lewat *inherited widget* yang hanya bisa diakses oleh widget turunannya, `MaterialApp` perlu diletakkan paling atas agar seluruh halaman bisa memakainya. Contohnya, `ItemCard` di proyek ini bisa memanggil `ScaffoldMessenger.of(context)` dan `MyHomePage` bisa memakai `Theme.of(context).colorScheme.primary` karena keduanya berada di bawah `MaterialApp`.

4. **`StatelessWidget` vs `StatefulWidget`**

   - **`StatelessWidget`** tidak punya state internal yang berubah. Tampilannya hanya bergantung pada parameter konstruktor (yang bersifat `final`) dan data dari `context`. Widget ini hanya di-*build* ulang jika induknya membangunnya kembali dengan parameter baru.
   - **`StatefulWidget`** memiliki objek `State` terpisah yang bertahan selama widget ada di tree. Saat data di dalamnya berubah, kita memanggil `setState()` dan Flutter memanggil ulang `build()` untuk memperbarui tampilan.

   Pilih **`StatelessWidget`** jika tampilan hanya bergantung pada input yang tidak berubah, misalnya `InfoCard` yang menampilkan NPM/nama/kelas, atau `ItemCard` yang hanya menampilkan ikon dan teks. Pilih **`StatefulWidget`** jika widget harus mengingat dan bereaksi terhadap perubahan data seiring waktu, misalnya counter, form input, checkbox, animasi, atau data yang diambil dari internet. Di proyek ini semua widget cukup stateless karena SnackBar dikelola oleh `ScaffoldMessenger`, bukan oleh state milik widget kita.

5. **`BuildContext`**

   `BuildContext` adalah "alamat" atau posisi sebuah widget di dalam widget tree (secara teknis, ia adalah `Element` milik widget tersebut). Lewat `context`, widget bisa mencari widget leluhurnya ke atas pohon dan mengakses data yang disediakan leluhur tersebut. Ini penting karena data seperti tema, ukuran layar, navigasi, dan SnackBar diwariskan dari atas dan hanya bisa diambil lewat `context`.

   Di metode `build(BuildContext context)`, Flutter memberikan `context` milik widget itu sendiri. Contoh penggunaannya di proyek ini:
   - `Theme.of(context).colorScheme.primary` untuk warna AppBar di `MyHomePage`.
   - `MediaQuery.of(context).size.width` untuk menghitung lebar `InfoCard`.
   - `ScaffoldMessenger.of(context).showSnackBar(...)` di `ItemCard` untuk menampilkan SnackBar.

   Karena pencarian dilakukan ke atas mulai dari posisi `context`, kita harus memakai `context` yang memang berada di bawah widget yang dicari. Contohnya, `ScaffoldMessenger.of(context)` akan gagal jika dipanggil dengan `context` yang berada di atas `MaterialApp`.

6. **Hot reload vs hot restart**

   - **Hot reload** (`r` di terminal / ikon petir) menyuntikkan kode Dart yang berubah ke Dart VM yang sedang berjalan, lalu Flutter mem-*build* ulang widget tree. **State aplikasi tetap dipertahankan**, misalnya nilai counter atau halaman yang sedang dibuka, sehingga sangat cepat untuk mengubah tampilan.
   - **Hot restart** (`R`) memuat ulang seluruh kode dan **menjalankan aplikasi dari awal** (`main()` dipanggil lagi), sehingga semua state hilang. Prosesnya lebih lambat dari hot reload, tetapi masih lebih cepat daripada full restart karena tidak perlu kompilasi ulang native.
   - **Full restart** (stop lalu `flutter run` lagi) membangun ulang aplikasi sepenuhnya, termasuk bagian native.

   Hot reload tidak cukup dan kita perlu **hot restart** saat:
   - Mengubah kode di `main()` atau `initState()`, karena keduanya tidak dijalankan ulang oleh hot reload.
   - Mengubah inisialisasi variabel global atau `static` (nilainya sudah terinisialisasi sebelumnya).
   - Mengubah tipe sebuah class, misalnya `StatelessWidget` menjadi `StatefulWidget`, atau mengubah enum dan tipe generik.

   Kita perlu **full restart** saat:
   - Menambah atau memperbarui package/plugin di `pubspec.yaml` yang punya kode native.
   - Mengubah kode native (Android/iOS), aset tertentu, atau konfigurasi seperti `AndroidManifest.xml`.

### Tugas 8

1. **`Navigator.push()`, `Navigator.pushReplacement()`, dan `Navigator.pop()`**

   `Navigator` mengelola halaman sebagai *stack* (tumpukan route).
   - `Navigator.push()` menaruh route baru **di atas** route sekarang. Halaman lama tetap ada di bawahnya, jadi pengguna bisa kembali dengan tombol back.
   - `Navigator.pushReplacement()` **mengganti** route paling atas dengan route baru. Halaman lama dibuang dari stack, jadi tombol back tidak kembali ke sana.
   - `Navigator.pop()` **menghapus** route paling atas sehingga pengguna kembali ke route di bawahnya. Di proyek ini `pop()` juga dipakai untuk menutup `AlertDialog`, karena dialog juga sebuah route.

   Kartu **Tambah Edukasi** di halaman utama memakai `Navigator.push()` (di `lib/widgets/project_card.dart`), sehingga stack menjadi `[MyHomePage, EducationFormPage]` dan tombol back bawaan perangkat membawa pengguna kembali ke halaman utama. Opsi **Home** di `LeftDrawer` memakai `Navigator.pushReplacement()` dengan `MyHomePage` sebagai route baru: halaman formulir yang sedang terbuka diganti oleh halaman utama, jadi stack tidak terus menumpuk setiap kali pengguna berpindah lewat drawer. Ini juga cara yang mudah untuk kembali ke halaman utama saat aplikasi dijalankan di Chrome.

2. **Konsistensi dengan `Scaffold`, `AppBar`, dan `Drawer`**

   `Scaffold` menyediakan kerangka yang sama untuk setiap halaman: slot `appBar` di atas, `drawer` di kiri, dan `body` di tengah. Karena halaman utama, form proyek, dan form edukasi memakai susunan yang sama, pengguna selalu menemukan judul di tempat yang sama dan ikon menu (hamburger) di pojok kiri atas. `LeftDrawer` ditulis sekali di `lib/widgets/left_drawer.dart` lalu dipakai (`drawer: const LeftDrawer()`) di ketiga halaman, sehingga menambah opsi baru seperti **Add Education** cukup dilakukan di satu tempat.

   Contoh warna tema: `MaterialApp` di `main.dart` memakai `ColorScheme.fromSeed(seedColor: Colors.indigo)`. Warna `Theme.of(context).colorScheme.primary` dipakai untuk latar `AppBar` di `MyHomePage` dan juga untuk `AppBar` serta tombol **Simpan** di `EducationFormPage`, sementara `DrawerHeader` memakai indigo. Jadi semua halaman memakai keluarga warna indigo yang sama, dan jika seed warna diubah, AppBar kedua halaman ikut berubah.

3. **Tata letak formulir, widget pengatur jarak, dan widget penggulir**

   Formulir disusun sebagai satu kolom vertikal (`Column` dengan `crossAxisAlignment: CrossAxisAlignment.stretch`): satu input per baris dengan lebar penuh, lalu tombol **Simpan** di paling bawah. Susunan ini paling mudah dibaca di layar ponsel yang sempit, urutan pengisiannya jelas dari atas ke bawah, dan label serta pesan error setiap kolom punya ruang yang cukup.

   - **Widget pengatur jarak:** `SingleChildScrollView(padding: EdgeInsets.all(16))` memberi jarak dari tepi layar, dan `SizedBox(height: 12)` di antara input (serta `SizedBox(height: 24)` sebelum tombol) memberi jarak yang seragam sehingga kolom tidak saling menempel dan pesan error tidak menabrak kolom berikutnya.
   - **Widget penggulir:** `SingleChildScrollView` membuat seluruh isi form bisa digulir. Saat keyboard muncul, `Scaffold` mengecilkan area `body`; tanpa penggulir, `Column` akan *overflow* (garis kuning-hitam) dan tombol **Simpan** bisa tertutup keyboard. Dengan penggulir, semua input dan tombol tetap bisa dijangkau. `SafeArea` menjaga isi tidak tertutup notch atau status bar. Halaman utama juga dibungkus `SingleChildScrollView` agar grid kartu aksi (sekarang dua baris) tidak meluap di layar pendek.

4. **`GlobalKey<FormState>`, `validator`, dan `validate()`**

   - `GlobalKey<FormState>` (`_formKey`) dipasang di widget `Form` sehingga kita bisa mengakses state form dari luar widget tree-nya, misalnya dari `onPressed` tombol **Simpan** lewat `_formKey.currentState`.
   - `validator` adalah fungsi di setiap `TextFormField` yang menerima nilai input dan mengembalikan `null` jika valid, atau `String` pesan error jika tidak valid.
   - `validate()` dipanggil saat **Simpan** ditekan. Method ini menjalankan semua `validator` di dalam `Form`, menampilkan pesan error di bawah kolom yang bermasalah, lalu mengembalikan `true` hanya jika semuanya valid. Dialog ringkasan hanya ditampilkan jika hasilnya `true`.

   Contoh nilai yang ditolak: kolom **IPK** diisi `4.5`. Kolom ini memakai `keyboardType: TextInputType.numberWithOptions(decimal: true)`, sehingga di ponsel yang muncul adalah keyboard angka, tetapi keyboard hanya membatasi *cara* mengetik, bukan *nilai* yang masuk akal. `4.5` adalah angka yang sah, tetapi di luar rentang IPK 0.00–4.00, jadi validator menolaknya dengan pesan *"IPK harus berada di antara 0.00 dan 4.00"*. Selain itu, keyboard angka tidak berlaku di Chrome/desktop, pengguna masih bisa menempelkan (*paste*) teks bebas, dan aturan seperti "tidak boleh hanya spasi" (`"   "` pada Nama Institusi), batas 100 karakter, atau "tanggal selesai tidak boleh sebelum tanggal mulai" sama sekali tidak bisa dijamin oleh jenis input. Karena itu validasi tetap diperlukan.

### Tugas 9

1. **`@JsonSerializable(fieldRename: FieldRename.snake)` dan `@JsonKey(includeToJson: false)`**

   Dengan model bertipe, bentuk data ditulis sekali di `lib/models/skill.dart` dan kode konversinya dibuat otomatis oleh `build_runner`. Kalau widget mengirim `Map<String, dynamic>` mentah, setiap layar harus menulis nama kunci sendiri sebagai string, tanpa bantuan compiler: salah ketik baru ketahuan saat request ditolak server, dan perubahan serializer harus dicari di banyak tempat. `FieldRename.snake` memetakan `categoryDisplay` ↔ `category_display` dan `starCount` ↔ `star_count`, jadi kode Dart tetap camelCase sementara JSON mengikuti DRF. `includeToJson: false` menandai field milik server agar tidak ikut dikirim.

   Contoh bug yang dicegah di model `Skill`: `id`, `category_display`, `level_display`, `star_count`, dan `is_starred` adalah field read-only yang dihitung server. Jika `Map` hasil GET dipakai ulang sebagai body POST, field-field itu ikut terkirim. DRF memang mengabaikan field read-only, tetapi klien jadi seolah-olah bisa mengatur jumlah bintang, dan `id` yang ikut terkirim bisa membingungkan saat kode diubah menjadi PUT/PATCH. Dengan `includeToJson: false`, `toJson()` hanya menghasilkan `name`, `category`, `level`, `logo`, dan `description`; ini juga dicek oleh test `toJson excludes server-owned fields`. Selain itu, `defaultValue` (mis. `logo: ''`, `level: 2`) mencegah crash `type 'Null' is not a subtype of type 'String'` kalau server mengirim field opsional bernilai `null` atau tidak mengirimnya sama sekali.

2. **`Future` di `initState()` dan `ApiException` alih-alih `null`**

   `build()` bisa dipanggil berkali-kali: saat `setState`, saat keyboard muncul, saat tema atau ukuran layar berubah, atau saat `AuthState` memanggil `notifyListeners()`. Jika `getSkills()` dipanggil di `build()`, setiap rebuild membuat `Future` baru. Akibatnya request HTTP terkirim berulang kali, `FutureBuilder` kembali ke state *waiting* sehingga daftar berkedip menjadi spinner, dan bisa terjadi loop request. Dengan membuat `Future` sekali di `initState()` dan menyimpannya di field `_skillsFuture`, rebuild hanya menggambar ulang hasil yang sama. Request baru dikirim hanya lewat `_reload()` (pull-to-refresh, tombol Retry, atau setelah menambah/menghapus).

   Jika `ApiClient` mengembalikan `null` untuk respons non-2xx, setiap pemanggil harus ingat mengecek `null`, dan informasinya hilang: kita tidak tahu apakah gagalnya karena 400, 401, 403, atau 500. Dengan melempar `ApiException(statusCode, body)`, error otomatis masuk ke `snapshot.hasError` di `FutureBuilder` (tampil pesan + tombol Retry) atau ke blok `catch` di form. Status code-nya juga bisa dipakai untuk memilih reaksi yang tepat: `handleApiError` menghapus sesi dan membuka Login untuk 401, menampilkan SnackBar "tidak punya izin" untuk 403, dan menampilkan pesan validasi pertama dari DRF untuk 400. Body mentah tidak ditampilkan ke pengguna (`userMessage`), karena bisa berisi halaman error HTML Django.

3. **`SessionAuthentication` vs `TokenAuthentication`**

   - **SessionAuthentication** menyimpan state login di server (tabel session) dan di browser sebagai cookie `sessionid`. Browser otomatis mengirim cookie itu di setiap request. Karena pengiriman otomatis inilah request yang mengubah data wajib membawa token CSRF, agar situs lain tidak bisa menumpang cookie pengguna.
   - **TokenAuthentication** memakai string token (tabel `authtoken_token`) yang dikirim klien secara eksplisit lewat header `Authorization: Token <key>`. Tidak ada cookie dan tidak perlu CSRF, karena situs lain tidak bisa membuat browser menambahkan header itu secara otomatis. Token bisa dicabut kapan saja (endpoint `auth/logout/` atau hapus lewat Admin).

   `myportofolio_mobile` memakai token karena aplikasi Flutter bukan browser. Aplikasi ini tidak punya cookie jar bawaan, tidak merender form Django sehingga tidak bisa mengambil token CSRF dengan mudah, dan di Flutter Web cookie lintas origin (`localhost:xxxx` → `localhost:8000`) juga bermasalah. Token cukup disimpan di `AuthState` lalu ditempel di header. `SessionAuthentication` tetap diaktifkan karena halaman web Django (`/skills/` dengan modal tambah/edit lewat `fetch` dan CSRF, serta Django Admin) masih memakai login berbasis session. Urutannya penting: `TokenAuthentication` diletakkan pertama sehingga request tanpa kredensial dibalas `401` dengan header `WWW-Authenticate`, yang dipakai aplikasi sebagai sinyal untuk login ulang. Jika session yang pertama, DRF akan membalas `403`.

4. **Job `build` dan `build_apk`, serta `*.g.dart` di `.gitignore`**

   - **`build`** memanggil reusable workflow `VeryGoodOpenSource/very_good_workflows/.github/workflows/flutter_package.yml@v2`. Di balik layar, workflow ini menyiapkan Flutter (channel stable), menjalankan `flutter pub get`, menjalankan perintah `setup` kita (`dart run build_runner build --delete-conflicting-outputs`), lalu memeriksa format dengan `dart format --set-exit-if-changed` pada `lib` dan `test`, menjalankan `flutter analyze` (gagal jika ada isu), menjalankan semua test dengan coverage (`very_good test --coverage` dengan urutan acak), dan mengecek coverage minimal (`min_coverage: 0`, file `*.g.dart` dikecualikan). Jika salah satu langkah gagal, job ini merah.
   - **`build_apk`** punya `needs: build`, jadi hanya berjalan jika `build` hijau. Job ini menyiapkan Flutter, menjalankan `pub get` dan `build_runner`, lalu `flutter build apk --release --dart-define=API_BASE_URL=...`, dan mengunggah `app-release.apk` sebagai artefak `app-release-apk` yang bisa diunduh dari halaman run di tab Actions. Ini bagian CD: setiap push ke `main` yang lolos CI otomatis menghasilkan APK siap pasang.

   `*.g.dart` di-ignore karena file itu adalah *hasil generasi* dari `lib/models/*.dart`, bukan sumber. Jika ikut di-commit, file itu bisa basi: seseorang mengubah `skill.dart` tetapi lupa menjalankan `build_runner`, dan repo berisi kode yang tidak cocok dengan modelnya. File itu juga membuat diff dan konflik merge penuh kode yang bukan tulisan kita. Karena CI selalu menjalankan `build_runner` lewat `setup` (di job `build`) dan langkah tersendiri (di job `build_apk`) sebelum analyze, test, atau build, file yang dipakai CI selalu dibuat ulang dari model terbaru. Karena alasan yang sama, `*.g.dart` juga dikecualikan di `analysis_options.yaml` dan dari perhitungan coverage.

## AI Disclosure

**Tools yang dipakai (semua tugas):** Claude Code (model Claude Opus 5.5) di ekstensi VS Code, dengan akses ke folder proyek dan terminal.

### Tugas 7

**Strategi prompting:** Saya memberikan arahan kepada Claude untuk membaca kode hasil Tutorial 08 terlebih dahulu dan perintah dari tugas 7, lalu hanya mengubah bagian yang belum memenuhi checklist.

**Bagian yang dibantu AI:**
- Menambahkan atribut `color` ke `ItemHomepage` dan memakai `item.color` di `ItemCard` (warna biru, hijau, merah).
- Memindahkan `InfoCard`, `ItemCard`, dan `ItemHomepage` ke `lib/widgets/` dan `lib/models/`, serta menambahkan komentar/docstring.
- Mengganti test counter bawaan (yang gagal karena aplikasi sudah tidak punya counter) dengan widget test untuk halaman utama dan SnackBar.
- Menyusun README ini, termasuk draf jawaban pertanyaan reflektif.
- Membuat commit bertahap dengan format *conventional commits*.

**Keterbatasan AI dan perbaikan:** Hasil AI diverifikasi dengan `flutter analyze` (*No issues found!*) dan `flutter test` (semua test lolos). AI tidak bisa melihat tampilan aplikasi secara langsung, jadi tampilan tetap saya cek sendiri dengan `flutter run`. Jawaban pertanyaan reflektif sudah saya baca ulang dan cocokkan dengan dokumentasi Flutter serta materi Tutorial 08 agar saya memahaminya sendiri.

### Tugas 8

**Strategi prompting:** Saya memberikan PDF soal Tugas 8 kepada Claude dan meminta Claude membaca kode hasil Tutorial 09 terlebih dahulu, lalu membuat formulir baru mengikuti pola `ProjectFormPage` dan drawer yang sudah ada, bekerja di branch `feat/tugas-8`.

**Bagian yang dibantu AI:**
- Membuat `lib/screens/education_form.dart` (field, validator, `showDatePicker`, dialog ringkasan).
- Menambahkan kartu **Tambah Edukasi** (`menu.dart`, `project_card.dart`) dan opsi **Add Education** di `left_drawer.dart`, serta membuat halaman utama bisa digulir.
- Menambahkan widget test untuk navigasi kartu/drawer dan validasi form edukasi.
- Menyusun draf jawaban pertanyaan reflektif Tugas 8.

**Keterbatasan AI dan perbaikan:** Test pertama buatan AI memakai `tester.pageBack()` untuk menguji tombol kembali dan gagal, karena halaman yang punya `drawer` menampilkan ikon hamburger, bukan panah kembali di `AppBar`. Test diperbaiki untuk mensimulasikan tombol back sistem (`handlePopRoute`), yang memang menjadi alur kembali dari kartu aksi. AI juga tidak bisa melihat tampilan secara langsung, sehingga tata letak di layar selebar ponsel (termasuk saat keyboard muncul) saya cek sendiri dengan `flutter run -d chrome`. Hasil akhir diverifikasi dengan `flutter analyze` (*No issues found!*) dan `flutter test` (8 test lolos).

### Tugas 9

**Strategi prompting:** Saya memberikan PDF soal Tugas 9 kepada Claude Code dan meminta Claude memeriksa kondisi repo Flutter dan backend Django terlebih dahulu (endpoint Tugas 6, form Tugas 8, status CI), lalu mengerjakan di branch `feat/tugas-9` dengan commit bertahap.

**Bagian yang dibantu AI:**
- Model `Skill` dan perluasan `ApiClient` (`getSkills`, `createSkill`, `deleteSkill`, helper header, `ApiException.userMessage`).
- `SkillListScreen`, `SkillDetailScreen`, `SkillFormPage`, helper `handleApiError`, serta kartu dan opsi drawer baru.
- Unit test `ApiClient`/`AuthState` dengan `MockClient` dan widget test alur Skill (daftar, Retry, login, POST, 401, 403, hapus).
- README: badge CI, instruksi setup, dan draf jawaban reflektif.

**Keterbatasan AI dan perbaikan:**
- Form Tugas 8 saya adalah Edukasi, sedangkan API Tugas 6 adalah Skills; model `Education` di Django tidak punya endpoint API. Claude memilih Skills karena endpoint dan test backend-nya sudah ada, sehingga form Skill dibuat baru dengan pola validasi dan layout form Tugas 8. Form Edukasi tetap lokal.
- Saat dicek, workflow CI dari Tutorial 10 ternyata belum pernah berjalan di GitHub, padahal file workflow-nya sudah ter-push. Status badge harus saya pastikan sendiri di tab Actions.
- Penambahan kartu Skill membuat kartu Tambah Edukasi pindah ke baris ketiga, dan test lama gagal karena kartunya berada di luar layar test. Test diperbaiki dengan `ensureVisible`.
- Penanganan error yang sebelumnya ditulis ulang di form Experience dipindah ke `handleApiError` agar 401/403/400 ditangani sama di semua layar.
- Hasil diverifikasi dengan `dart format --set-exit-if-changed`, `flutter analyze` (*No issues found!*), dan `flutter test` (28 test lolos). Alur end-to-end dengan server Django asli dan uji 401 lewat Django Admin saya jalankan sendiri.
