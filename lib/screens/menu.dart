import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/item_homepage.dart';
import 'package:myportofolio_mobile/widgets/info_card.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:myportofolio_mobile/widgets/project_card.dart';

/// Halaman utama aplikasi MyPortfolio.
///
/// Menampilkan tiga [InfoCard] berisi identitas pemilik portofolio dan
/// sekumpulan [ItemCard] sebagai tombol aksi.
class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  final String npm = "2506622481";
  final String nama = "I Gede Devadatta";
  final String kelas = "PBP A";

  /// Daftar tombol aksi; setiap item punya warna latar yang berbeda.
  final List<ItemHomepage> items = const [
    ItemHomepage("Lihat Pengalaman", Icons.work, Colors.blue),
    ItemHomepage("Tambah Pengalaman", Icons.add_circle, Colors.green),
    ItemHomepage("Lihat Skill", Icons.psychology, Colors.teal),
    ItemHomepage("Tambah Skill", Icons.add_task, Colors.purple),
    ItemHomepage("Tambah Edukasi", Icons.school, Colors.orange),
    ItemHomepage("Logout", Icons.logout, Colors.red),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'MyPortfolio',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const LeftDrawer(),
      // Dapat digulir agar grid kartu aksi tidak meluap di layar pendek.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Baris berisi identitas pemilik portofolio.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                InfoCard(title: 'NPM', content: npm),
                InfoCard(title: 'Name', content: nama),
                InfoCard(title: 'Class', content: kelas),
              ],
            ),
            const SizedBox(height: 16.0),
            Center(
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 16.0),
                    child: Text(
                      'Selamat datang di MyPortfolio Mobile!',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18.0,
                      ),
                    ),
                  ),
                  // Grid tombol aksi, tiga kolom.
                  GridView.count(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    children: items.map((item) => ItemCard(item)).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
