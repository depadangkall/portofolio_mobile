import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/skill_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _skill(int id, String name) => {
  'id': id,
  'name': name,
  'category': 'hard',
  'category_display': 'Hard Skill',
  'level': 3,
  'level_display': 'Advanced',
  'logo': '',
  'description': 'Dipakai di proyek kuliah',
  'star_count': 1,
  'is_starred': false,
  'starred_by_names': '',
};

/// Backend skill palsu yang menyimpan data di memori seperti Django.
class FakeSkillBackend {
  final List<Map<String, dynamic>> skills = [_skill(1, 'Django')];
  int? failStatus;
  bool failGetOnce = false;
  http.Request? lastPost;

  late final MockClient client = MockClient((request) async {
    final path = request.url.path;
    if (request.method == 'GET' && path == '/api/v1/skills/') {
      if (failGetOnce) {
        failGetOnce = false;
        return http.Response('oops', 500);
      }
      return http.Response(jsonEncode(skills), 200);
    }
    if (request.method == 'POST' && path == '/api/v1/auth/token/') {
      return http.Response('{"token": "fresh"}', 200);
    }
    if (request.method == 'POST' && path == '/api/v1/skills/') {
      lastPost = request;
      if (failStatus != null) {
        return http.Response('{"detail": "nope"}', failStatus!);
      }
      final created = {
        ..._skill(skills.length + 1, ''),
        ...jsonDecode(request.body) as Map<String, dynamic>,
        'level_display': 'Expert',
      };
      skills.add(created);
      return http.Response(jsonEncode(created), 201);
    }
    if (request.method == 'DELETE' && path.startsWith('/api/v1/skills/')) {
      final id = int.parse(path.split('/')[4]);
      skills.removeWhere((s) => s['id'] == id);
      return http.Response('', 204);
    }
    if (path == '/api/v1/auth/logout/') return http.Response('', 204);
    return http.Response('not found', 404);
  });

  ApiClient get api => ApiClient(client: client, baseUrl: 'http://test');
}

Widget _app(ApiClient api, Widget home, {String? token}) {
  return MultiProvider(
    providers: [
      Provider.value(value: api),
      ChangeNotifierProvider(
        create: (_) => AuthState(api, initialToken: token),
      ),
    ],
    child: MaterialApp(home: home),
  );
}

Future<void> _login(WidgetTester tester) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Username'), 'me');
  await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'pw');
  await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
  await tester.pumpAndSettle();
}

void main() {
  late FakeSkillBackend backend;

  setUp(() => backend = FakeSkillBackend());

  testWidgets('Daftar skill publik dan detail menampilkan semua field', (
    tester,
  ) async {
    await tester.pumpWidget(_app(backend.api, const SkillListScreen()));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Django'), findsOneWidget);
    expect(find.text('Hard Skill · Advanced'), findsOneWidget);

    await tester.tap(find.text('Django'));
    await tester.pumpAndSettle();
    expect(find.text('Advanced (3/4)'), findsOneWidget);
    expect(find.text('Dipakai di proyek kuliah'), findsOneWidget);
    // Belum login: tombol hapus tidak tampil.
    expect(find.byTooltip('Hapus skill'), findsNothing);
  });

  testWidgets('Error memuat daftar menampilkan Retry, lalu daftar kosong', (
    tester,
  ) async {
    backend.failGetOnce = true;
    backend.skills.clear();
    await tester.pumpWidget(_app(backend.api, const SkillListScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal memuat skill.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No skills found.'), findsOneWidget);
  });

  testWidgets('Kartu Tambah Skill meminta login lalu membuka form', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(apiClient: backend.api));

    await tester.ensureVisible(find.text('Tambah Skill'));
    await tester.tap(find.text('Tambah Skill'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Login'), findsOneWidget);

    await _login(tester);
    expect(find.text('Add Skill Form'), findsOneWidget);
  });

  testWidgets('Form skill validasi, POST dengan token, lalu daftar segar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(backend.api, const SkillListScreen(), token: 'abc'),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Tambah Skill'));
    await tester.pumpAndSettle();
    expect(find.text('Add Skill Form'), findsOneWidget);

    // Nama hanya spasi dan URL tidak valid ditolak tanpa request.
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), '   ');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Logo URL (Optional)'),
      'ftp://logo',
    );
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Nama skill tidak boleh kosong!'), findsOneWidget);
    expect(find.text('Masukkan URL yang valid (http/https)!'), findsOneWidget);
    expect(backend.lastPost, isNull);

    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Dart');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Logo URL (Optional)'),
      'https://dart.dev/logo.png',
    );
    await tester.tap(find.text('Intermediate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expert').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final post = backend.lastPost!;
    expect(post.headers['Authorization'], 'Token abc');
    expect(jsonDecode(post.body)['level'], 4);
    expect(find.text('Skill berhasil ditambahkan!'), findsOneWidget);

    await tester.tap(find.text('Lihat Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Dart'), findsOneWidget);
  });

  testWidgets('401 saat menyimpan menghapus sesi dan meminta login ulang', (
    tester,
  ) async {
    backend.failStatus = 401;
    await tester.pumpWidget(
      _app(backend.api, const SkillListScreen(), token: 'deleted-token'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah Skill'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Go');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Login'), findsOneWidget);
    expect(find.text('Sesi berakhir, silakan login kembali.'), findsOneWidget);
  });

  testWidgets('403 saat menyimpan menampilkan SnackBar tanpa logout', (
    tester,
  ) async {
    backend.failStatus = 403;
    await tester.pumpWidget(
      _app(backend.api, const SkillListScreen(), token: 'visitor'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah Skill'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Go');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.text('Akun ini tidak punya izin untuk aksi tersebut.'),
      findsOneWidget,
    );
    expect(find.text('Add Skill Form'), findsOneWidget);
  });

  testWidgets('Pengguna login bisa menghapus skill dari detail', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(backend.api, const SkillListScreen(), token: 'abc'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Django'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hapus skill'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('No skills found.'), findsOneWidget);
    expect(backend.skills, isEmpty);
  });
}
