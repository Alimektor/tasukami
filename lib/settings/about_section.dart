import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/settings/privacy_page.dart';
import 'package:tasukami/version.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutSection extends StatelessWidget {
  static final _sourceCode = Uri.https('github.com', '/Alimektor/tasukami');

  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return Column(
      children: [
        ListTile(title: Text(texts.version), subtitle: const Text(version)),
        ListTile(
          title: Text(texts.sourceCode),
          subtitle: Text('${_sourceCode.host}${_sourceCode.path}'),
          trailing: const Icon(Icons.open_in_new),
          onTap: () => launchUrl(_sourceCode),
        ),
        ListTile(
          title: Text(texts.privacyPolicy),
          onTap: () => PrivacyPage.open(context),
        ),
        ListTile(
          title: Text(texts.licenses),
          onTap: () => showLicensePage(
            context: context,
            applicationName: 'Tasukami',
            applicationVersion: version,
          ),
        ),
      ],
    );
  }
}
