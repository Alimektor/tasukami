import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/page_body.dart';

/// Shows PRIVACY.md, which is a part of the application, so it needs no network.
class PrivacyPage extends StatefulWidget {
  const PrivacyPage({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (context) => const PrivacyPage()),
  );

  @override
  State<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends State<PrivacyPage> {
  late final Future<String> _text = rootBundle.loadString('PRIVACY.md');

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(Texts.of(context).privacyPolicy)),
    body: PageBody(
      child: FutureBuilder(
        future: _text,
        builder: (context, snapshot) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final line in (snapshot.data ?? '').split('\n'))
              // The title is already in the header.
              if (line.isNotEmpty && !line.startsWith('# '))
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildLine(context, line),
                ),
          ],
        ),
      ),
    ),
  );

  Widget _buildLine(BuildContext context, String line) {
    if (line.startsWith('## ')) {
      return Semantics(
        header: true,
        child: Text(
          line.substring(3),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      );
    }
    return Text(line.startsWith('- ') ? '• ${line.substring(2)}' : line);
  }
}
