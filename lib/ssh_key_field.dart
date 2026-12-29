import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/secret_store.dart';
import 'package:tasukami/ssh_key.dart';
import 'package:tasukami/task_list_provider.dart';

/// Saves a pasted private SSH key. A saved key is never shown again.
class SshKeyField extends ConsumerStatefulWidget {
  const SshKeyField({super.key});

  @override
  ConsumerState<SshKeyField> createState() => _SshKeyFieldState();
}

class _SshKeyFieldState extends ConsumerState<SshKeyField> {
  final _key = TextEditingController();
  final _passphrase = TextEditingController();
  bool _hasKey = false;
  bool _isBusy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run(() async {
      final key = await ref.read(secretStoreProvider).read(Secret.sshKey);
      _hasKey = key != null;
    });
  }

  @override
  void dispose() {
    _key.dispose();
    _passphrase.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_isBusy) return;
    _isBusy = true;
    String? error;
    try {
      await action();
    } catch (failure) {
      error = messageOf(failure);
    }
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _error = error;
    });
  }

  Future<void> _save() => _run(() async {
    final key = parsePrivateKey(_key.text, passphrase: _passphrase.text);
    final secrets = ref.read(secretStoreProvider);
    await secrets.write(Secret.sshPassphrase, _passphrase.text);
    await secrets.write(Secret.sshKey, key);
    _hasKey = true;
    if (!mounted) return;
    _key.clear();
    _passphrase.clear();
  });

  Future<void> _remove() => _run(() async {
    final secrets = ref.read(secretStoreProvider);
    await secrets.write(Secret.sshKey, '');
    await secrets.write(Secret.sshPassphrase, '');
    _hasKey = false;
  });

  @override
  Widget build(BuildContext context) {
    if (_hasKey) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(Texts.of(context).sshKeySaved)),
              TextButton(
                onPressed: _remove,
                child: Text(Texts.of(context).remove),
              ),
            ],
          ),
          if (_error case final error?)
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        TextField(
          key: const ValueKey('private key'),
          controller: _key,
          minLines: 3,
          maxLines: 5,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: Texts.of(context).sshKey,
            hintText: '-----BEGIN OPENSSH PRIVATE KEY-----',
            helperText: Texts.of(context).sshKeyHelp,
            helperMaxLines: 3,
            errorText: _error,
            errorMaxLines: 3,
          ),
        ),
        TextField(
          key: const ValueKey('passphrase'),
          controller: _passphrase,
          obscureText: true,
          onSubmitted: (_) => _save(),
          decoration: InputDecoration(
            labelText: Texts.of(context).passphrase,
            helperText: Texts.of(context).passphraseHelp,
          ),
        ),
        FilledButton(onPressed: _save, child: Text(Texts.of(context).saveKey)),
      ],
    );
  }
}
