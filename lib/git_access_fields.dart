import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/secret_store.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/ssh_key_field.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_store_provider.dart';

/// Changes how to sign in to a Git server.
class GitAccessFields extends ConsumerStatefulWidget {
  const GitAccessFields({super.key});

  @override
  ConsumerState<GitAccessFields> createState() => _GitAccessFieldsState();
}

class _GitAccessFieldsState extends ConsumerState<GitAccessFields> {
  late final _key = TextEditingController(
    text: ref.read(settingsProvider).sshKey,
  );
  final _token = TextEditingController();

  @override
  void dispose() {
    _key.dispose();
    _token.dispose();
    super.dispose();
  }

  Future<void> _saveToken() async {
    final messenger = ScaffoldMessenger.of(context);
    final texts = Texts.of(context);
    final token = _token.text.trim();
    String message;
    try {
      await ref.read(secretStoreProvider).write(Secret.token, token);
      message = token.isEmpty ? texts.tokenRemoved : texts.tokenSaved;
      _token.clear();
    } catch (error) {
      message = messageOf(error);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 16,
      children: [
        if (isDesktop)
          TextField(
            key: const ValueKey('ssh key'),
            controller: _key,
            onChanged: ref.read(settingsProvider.notifier).setSshKey,
            decoration: InputDecoration(
              labelText: Texts.of(context).sshKey,
              hintText: '~/.ssh/id_ed25519',
              helperText: Texts.of(context).sshKeyFileHelp,
              helperMaxLines: 3,
            ),
          )
        else
          const SshKeyField(),
        TextField(
          key: const ValueKey('token'),
          controller: _token,
          obscureText: true,
          onSubmitted: (_) => _saveToken(),
          decoration: InputDecoration(
            labelText: Texts.of(context).token,
            helperText: Texts.of(context).tokenHelp,
            helperMaxLines: 3,
            suffixIcon: IconButton(
              tooltip: Texts.of(context).saveToken,
              onPressed: _saveToken,
              icon: const Icon(Icons.check),
            ),
          ),
        ),
      ],
    );
  }
}
