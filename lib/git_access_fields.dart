import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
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
    final token = _token.text.trim();
    String message;
    try {
      await ref.read(secretStoreProvider).write(Secret.token, token);
      message = token.isEmpty ? 'The token is removed' : 'The token is saved';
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
            decoration: const InputDecoration(
              labelText: 'SSH private key',
              hintText: '~/.ssh/id_ed25519',
              helperText:
                  'Leave it empty to use keys from ~/.ssh/config and the '
                  'SSH agent. A key with a passphrase works only with the '
                  'agent.',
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
            labelText: 'Token for HTTPS',
            helperText:
                'It is kept in the secure storage of the system and is not '
                'shown again. Save an empty one to remove it.',
            helperMaxLines: 3,
            suffixIcon: IconButton(
              tooltip: 'Save token',
              onPressed: _saveToken,
              icon: const Icon(Icons.check),
            ),
          ),
        ),
      ],
    );
  }
}
