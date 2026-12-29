import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/git_access_fields.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_git/tasukami_git.dart';

/// Asks the same questions as `tasu sync` and connects a repository.
///
/// Nothing is changed until the last button is pressed.
class SyncSetupPage extends ConsumerStatefulWidget {
  const SyncSetupPage({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (context) => const SyncSetupPage()),
  );

  @override
  ConsumerState<SyncSetupPage> createState() => _SyncSetupPageState();
}

class _SyncSetupPageState extends ConsumerState<SyncSetupPage> {
  final _address = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();

  /// Whether the current state of files is known.
  bool _isLoaded = false;

  /// Whether the directory already has a repository with an upstream.
  bool _isReady = false;

  /// The repository has an address, so another one is impossible.
  bool _hasAddress = false;
  GitSetupState? _state;
  TaskSource? _source;
  String? _error;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _run(() async {
      final setup = await ref.read(gitSetupProvider.future);
      final isReady = await setup.isConfigured();
      final address = await setup.address();
      if (!mounted) return;
      _isLoaded = true;
      _isReady = isReady;
      _hasAddress = address != null;
      _address.text = address ?? '';
    });
  }

  @override
  void dispose() {
    _address.dispose();
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    String? error;
    try {
      await action();
    } catch (failure) {
      error = messageOf(failure);
    }
    if (!mounted) return;
    setState(() {
      _error = error;
      _isBusy = false;
    });
  }

  Future<void> _check() => _run(() async {
    final setup = await ref.read(gitSetupProvider.future);
    final state = await setup.inspect(_address.text);
    if (!mounted) return;
    _state = state;
    _source = null;
  });

  Future<void> _connect(GitSetupState state) => _run(() async {
    final setup = await ref.read(gitSetupProvider.future);
    final backups = await setup.connect(
      state,
      source: _source ?? TaskSource.remote,
      author: state.needsAuthor
          ? (name: _name.text.trim(), email: _email.text.trim())
          : null,
    );
    await _finish(
      backups.isEmpty
          ? 'Connected'
          : 'Connected. Copies of old files: ${backups.join(', ')}',
    );
  });

  /// The config goes last, so it never refers to an unfinished repository.
  Future<void> _finish(String message) async {
    await ref.read(syncProvider.notifier).setEnabled(true);
    await ref.read(taskListProvider.notifier).refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    Navigator.pop(context);
  }

  bool _canConnect(GitSetupState state) =>
      !_isBusy &&
      (!state.needsChoice || _source != null) &&
      (!state.needsAuthor ||
          _name.text.trim().isNotEmpty && _email.text.trim().isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Synchronization')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                ...switch (_state) {
                  _ when !_isLoaded => const <Widget>[],
                  final state? => _buildPlan(state),
                  null when _isReady => _buildReady(),
                  null => _buildAddress(),
                },
                if (_error case final error?)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      error,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                if (_isBusy)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: LinearProgressIndicator(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildReady() => [
    Text('Tasks are already in a repository connected to ${_address.text}.'),
    const SizedBox(height: 16),
    Align(
      alignment: Alignment.centerLeft,
      child: FilledButton(
        onPressed: _isBusy
            ? null
            : () => _run(() => _finish('Synchronization is on')),
        child: const Text('Turn on'),
      ),
    ),
  ];

  List<Widget> _buildAddress() => [
    const Text(
      'Create an empty private repository on a server, or use the one that '
      'already has your tasks.',
    ),
    const SizedBox(height: 16),
    TextField(
      key: const ValueKey('address'),
      controller: _address,
      readOnly: _hasAddress,
      autocorrect: false,
      onSubmitted: (_) => _check(),
      decoration: const InputDecoration(
        labelText: 'Address',
        hintText: 'git@github.com:user/todo.git',
      ),
    ),
    const SizedBox(height: 16),
    const GitAccessFields(),
    const SizedBox(height: 16),
    Align(
      alignment: Alignment.centerLeft,
      child: FilledButton(
        onPressed: _isBusy ? null : _check,
        child: const Text('Check access'),
      ),
    ),
  ];

  List<Widget> _buildPlan(GitSetupState state) {
    final theme = Theme.of(context);
    return [
      Text(
        state.isRemoteEmpty
            ? 'The repository is empty. Your tasks will be sent there.'
            : 'The repository already has files.',
        style: theme.textTheme.titleMedium,
      ),
      const SizedBox(height: 8),
      Text('${state.address}, branch ${state.branch}'),
      for (final file in state.files)
        Text(
          '${file.name}: ${file.localTasks} here, '
          '${file.remoteTasks} in the repository',
        ),
      if (!state.hasRepository)
        Text('A Git repository will be created in ${state.directory}'),
      if (state.needsChoice) ...[
        const SizedBox(height: 16),
        Text(
          'Tasks are different. Which ones to use?',
          style: theme.textTheme.titleMedium,
        ),
        RadioGroup<TaskSource>(
          groupValue: _source,
          onChanged: (source) => setState(() => _source = source),
          child: const Column(
            children: [
              RadioListTile(
                value: TaskSource.remote,
                title: Text('From the repository'),
                subtitle: Text('Copies of local files are kept'),
              ),
              RadioListTile(
                value: TaskSource.merged,
                title: Text('All from both'),
                subtitle: Text(
                  'Tasks removed from one of the lists will return',
                ),
              ),
            ],
          ),
        ),
      ],
      if (state.needsAuthor) ...[
        const SizedBox(height: 16),
        Text('Author of changes', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('author name'),
          controller: _name,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('author email'),
          controller: _email,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Email',
            helperText: 'They are saved only in this repository',
          ),
        ),
      ],
      const SizedBox(height: 24),
      Row(
        children: [
          TextButton(
            onPressed: _isBusy ? null : () => setState(() => _state = null),
            child: const Text('Back'),
          ),
          const Spacer(),
          FilledButton(
            onPressed: _canConnect(state) ? () => _connect(state) : null,
            child: const Text('Connect'),
          ),
        ],
      ),
    ];
  }
}
