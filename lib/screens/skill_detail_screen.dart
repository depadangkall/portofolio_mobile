import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/skill.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:provider/provider.dart';

/// Detail satu [Skill], menampilkan seluruh field dari API.
///
/// Pengguna yang login bisa menghapus skill (`DELETE /api/v1/skills/<id>/`).
/// Jika berhasil, halaman ditutup dengan hasil `true` agar daftar disegarkan.
class SkillDetailScreen extends StatefulWidget {
  const SkillDetailScreen({required this.skill, super.key});

  final Skill skill;

  @override
  State<SkillDetailScreen> createState() => _SkillDetailScreenState();
}

class _SkillDetailScreenState extends State<SkillDetailScreen> {
  bool _isDeleting = false;

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus skill?'),
        content: Text('"${widget.skill.name}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (!await ensureLoggedIn(context) || !mounted) return;

    final token = context.read<AuthState>().token!;
    final api = context.read<ApiClient>();
    setState(() => _isDeleting = true);
    try {
      await api.deleteSkill(widget.skill.id!, token: token);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('"${widget.skill.name}" dihapus.')),
        );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      await handleApiError(context, e);
    }
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final skill = widget.skill;
    final isLoggedIn = context.watch<AuthState>().isLoggedIn;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          skill.name,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (isLoggedIn && skill.id != null)
            IconButton(
              tooltip: 'Hapus skill',
              onPressed: _isDeleting ? null : _delete,
              icon: _isDeleting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (skill.logo.isNotEmpty) ...[
              Center(
                child: Image.network(
                  skill.logo,
                  height: 96,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.broken_image, size: 64),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text(skill.name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            _row('Kategori', skill.categoryLabel),
            _row('Level', '${skill.levelLabel} (${skill.level}/4)'),
            _row('Logo URL', skill.logo.isEmpty ? '-' : skill.logo),
            _row(
              'Deskripsi',
              skill.description.isEmpty ? '-' : skill.description,
            ),
            _row('Bintang', '${skill.starCount}'),
          ],
        ),
      ),
    );
  }
}
