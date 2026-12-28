import "package:ciyue/services/proton_translate.dart";
import "package:ciyue/services/translation_sources.dart";
import "package:ciyue/src/generated/i18n/app_localizations.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";

Future<void> _open(BuildContext context, Uri uri, {String? copy}) async {
  try {
    if (copy != null) await Clipboard.setData(ClipboardData(text: copy));
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {
    // Never include user text or a platform error in the notification.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.protonOpenFailed)),
    );
  }
}

class ProtonWebButton extends StatelessWidget {
  const ProtonWebButton(this.input, {super.key});
  final TextEditingController input;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return TextButton.icon(
      icon: const Icon(Icons.open_in_new, size: 18),
      label: Text(l.protonWeb),
      onPressed: () async {
        final text = input.text;
        if (text.trim().isEmpty) return _open(context, protonWeb);
        final copy = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l.protonWeb),
            content: Text(l.protonPaste),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.cancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.protonOpen),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l.protonCopy),
              ),
            ],
          ),
        );
        if (context.mounted && copy != null) {
          await _open(context, protonWeb, copy: copy ? text : null);
        }
      },
    );
  }
}

class ProtonKeyField extends StatefulWidget {
  const ProtonKeyField({required this.refresh, super.key});
  final VoidCallback refresh;
  @override
  State<ProtonKeyField> createState() => _ProtonKeyFieldState();
}

class _ProtonKeyFieldState extends State<ProtonKeyField> {
  final input = TextEditingController();
  bool saving = false;
  static const source = ProtonSource();

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> update(String key) async {
    setState(() => saving = true);
    try {
      await source.setKey(key);
      if (!mounted) return;
      input.clear();
      widget.refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.protonSaveFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      children: [
        TextField(
          controller: input,
          enabled: !saving,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          decoration: InputDecoration(labelText: l.protonKey),
          onChanged: (_) => setState(() {}),
        ),
        Wrap(
          children: [
            TextButton(
              onPressed: () => _open(context, protonUsage),
              child: Text(l.protonGetKey),
            ),
            TextButton(
              onPressed: saving || input.text.trim().isEmpty
                  ? null
                  : () => update(input.text),
              child: Text(l.save),
            ),
            if (source.isConfigured)
              TextButton(
                onPressed: saving ? null : () => update(""),
                child: Text(l.delete),
              ),
          ],
        ),
      ],
    );
  }
}
