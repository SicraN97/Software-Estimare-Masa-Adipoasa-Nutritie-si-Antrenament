import 'package:material_ui/material_ui.dart';

import '../../../core/app_locale.dart';
import '../data/backend_server_settings.dart';

class BackendUrlSettingsDialog extends StatefulWidget {
  const BackendUrlSettingsDialog({super.key});

  @override
  State<BackendUrlSettingsDialog> createState() =>
      _BackendUrlSettingsDialogState();
}

class _BackendUrlSettingsDialogState extends State<BackendUrlSettingsDialog> {
  late final TextEditingController _controller;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorKey;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: BackendServerSettings.defaultBaseUrl,
    );
    _loadSavedUrl();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadSavedUrl() async {
    try {
      final savedUrl = await BackendServerSettings.loadBaseUrl();
      if (!mounted) return;
      _controller.text = savedUrl;
      setState(() => _isLoading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorKey = 'url_load_error';
      });
    }
  }

  Future<void> _save() async {
    final value = _controller.text.trim();
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      setState(() => _errorKey = 'url_invalid');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorKey = null;
    });
    try {
      final normalizedUrl = value.replaceFirst(RegExp(r'/+$'), '');
      final saved = await BackendServerSettings.saveBaseUrl(normalizedUrl);
      if (!mounted) return;
      if (!saved) {
        setState(() {
          _isSaving = false;
          _errorKey = 'url_save_error';
        });
        return;
      }
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorKey = 'url_save_error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AppLocale.text(context, 'server_dialog_title')),
      content: SizedBox(
        width: 420,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TextField(
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: AppLocale.text(context, 'url_label'),
                  hintText: BackendServerSettings.defaultBaseUrl,
                  border: const OutlineInputBorder(),
                  errorText: _errorKey == null
                      ? null
                      : AppLocale.text(context, _errorKey!),
                ),
                onSubmitted: (_) => _save(),
              ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(AppLocale.text(context, 'cancel')),
        ),
        FilledButton(
          onPressed: _isLoading || _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(AppLocale.text(context, 'save')),
        ),
      ],
    );
  }
}
