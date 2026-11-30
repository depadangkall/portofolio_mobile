import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

/// Memastikan pengguna sudah login; jika belum, membuka [LoginScreen].
///
/// Mengembalikan `true` jika pengguna sudah atau baru saja berhasil login,
/// dan `false` jika pengguna menutup halaman login tanpa login.
Future<bool> ensureLoggedIn(BuildContext context) async {
  if (context.read<AuthState>().isLoggedIn) return true;

  final loggedIn = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (context) => const LoginScreen()),
  );
  return loggedIn ?? false;
}

/// Menangani error dari request yang butuh token.
///
/// Pada 401 (token dihapus/kedaluwarsa), sesi lokal dihapus lalu pengguna
/// diminta login kembali. Status lain ditampilkan lewat [SnackBar].
Future<void> handleApiError(BuildContext context, Object error) async {
  final messenger = ScaffoldMessenger.of(context);
  void show(String message) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  if (error is! ApiException) {
    show('Tidak dapat terhubung ke server.');
    return;
  }

  show(error.userMessage);
  if (error.statusCode == 401) {
    await context.read<AuthState>().logout();
    if (!context.mounted) return;
    await ensureLoggedIn(context);
  }
}
