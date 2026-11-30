import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/skill.dart';
import 'package:myportofolio_mobile/screens/skill_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Formulir tambah skill yang dikirim ke `POST /api/v1/skills/`.
///
/// Mengikuti pola validasi form Tugas 8 dan field `SkillSerializer`:
/// Name, Category, Level, Logo URL (opsional, hard skill saja), Description.
class SkillFormPage extends StatefulWidget {
  const SkillFormPage({this.openedFromList = false, super.key});

  /// `true` jika dibuka dari [SkillListScreen]; tombol "Lihat Daftar" lalu
  /// cukup menutup form dengan hasil `true` agar daftar disegarkan.
  final bool openedFromList;

  @override
  State<SkillFormPage> createState() => _SkillFormPageState();
}

class _SkillFormPageState extends State<SkillFormPage> {
  final _formKey = GlobalKey<FormState>();

  /// Sama dengan `max_length` pada model Django.
  static const int _maxNameLength = 100;
  static const int _maxLogoLength = 500;

  final _nameController = TextEditingController();
  final _logoController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _category = 'hard';
  int _level = 2;
  bool _isSubmitting = false;

  bool get _isSoftSkill => _category == 'soft';

  @override
  void dispose() {
    _nameController.dispose();
    _logoController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Nama skill tidak boleh kosong!';
    if (text.length > _maxNameLength) {
      return 'Nama skill maksimal $_maxNameLength karakter!';
    }
    return null;
  }

  /// Logo opsional, tetapi jika diisi harus URL http/https yang valid.
  String? _validateLogo(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    if (text.length > _maxLogoLength) {
      return 'URL maksimal $_maxLogoLength karakter!';
    }
    final uri = Uri.tryParse(text);
    final isValid =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    return isValid ? null : 'Masukkan URL yang valid (http/https)!';
  }

  void _resetForm() {
    _formKey.currentState!.reset();
    _nameController.clear();
    _logoController.clear();
    _descriptionController.clear();
    setState(() {
      _category = 'hard';
      _level = 2;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Route guard: pengiriman tetap dicek walaupun form dibuka tanpa guard.
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;

    final token = context.read<AuthState>().token!;
    final api = context.read<ApiClient>();
    final newSkill = Skill(
      name: _nameController.text.trim(),
      category: _category,
      level: _level,
      // Backend mengosongkan logo soft skill; dikirim kosong agar konsisten.
      logo: _isSoftSkill ? '' : _logoController.text.trim(),
      description: _descriptionController.text.trim(),
    );

    setState(() => _isSubmitting = true);
    try {
      final created = await api.createSkill(newSkill, token: token);
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      await _showSuccessDialog(created);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      await handleApiError(context, e);
    }
  }

  void _goToList() {
    if (widget.openedFromList) {
      Navigator.pop(context, true);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const SkillListScreen()),
      );
    }
  }

  Future<void> _showSuccessDialog(Skill created) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Skill berhasil ditambahkan!'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Name: ${created.name}'),
                Text('Category: ${created.categoryLabel}'),
                Text('Level: ${created.levelLabel}'),
                Text('Logo: ${created.logo.isEmpty ? '-' : created.logo}'),
                Text(
                  'Description: '
                  '${created.description.isEmpty ? '-' : created.description}',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Tambah Lagi'),
              onPressed: () {
                Navigator.pop(dialogContext);
                _resetForm();
              },
            ),
            TextButton(
              child: const Text('Lihat Daftar'),
              onPressed: () {
                Navigator.pop(dialogContext);
                _goToList();
              },
            ),
          ],
        );
      },
    );
  }

  InputDecoration _decoration(String label, {String? hint, String? helper}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5.0)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Add Skill Form',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: primary,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const LeftDrawer(),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  maxLength: _maxNameLength,
                  textInputAction: TextInputAction.next,
                  decoration: _decoration('Name', hint: 'Contoh: Flutter'),
                  validator: _validateName,
                ),
                const SizedBox(height: 12.0),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: _decoration('Category'),
                  items: Skill.categories.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _category = value!),
                ),
                const SizedBox(height: 12.0),
                DropdownButtonFormField<int>(
                  initialValue: _level,
                  decoration: _decoration('Level'),
                  items: Skill.levels.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _level = value!),
                ),
                const SizedBox(height: 12.0),
                TextFormField(
                  controller: _logoController,
                  enabled: !_isSoftSkill,
                  keyboardType: TextInputType.url,
                  decoration: _decoration(
                    'Logo URL (Optional)',
                    hint: 'https://...',
                    helper: _isSoftSkill
                        ? 'Soft skill tidak memakai logo.'
                        : null,
                  ),
                  validator: _isSoftSkill ? null : _validateLogo,
                ),
                const SizedBox(height: 12.0),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  decoration: _decoration('Description (Optional)'),
                ),
                const SizedBox(height: 24.0),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14.0),
                  ),
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
