import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:git2dart/git2dart.dart';
import 'package:git2dart_binaries/git2dart_binaries.dart' show LibGit2Error;
import 'package:path/path.dart' as p;
import 'package:tasukami/git_access.dart';
import 'package:tasukami/ssh_key.dart';
import 'package:tasukami_core/tasukami_core.dart';
import 'package:tasukami_git/tasukami_git.dart';

/// Keys of SSH servers that are not in "~/.ssh/known_hosts".
///
/// A host has a port if it is not the usual one: `example.com:2222`.
abstract interface class HostKeys {
  /// Returns the trusted fingerprint of [host], as `SHA256:...`.
  String? fingerprintOf(String host);

  /// Asks the user whether to trust [host] with a new [fingerprint].
  Future<bool> confirm(String host, String fingerprint);
}

/// Uses libgit2, so the `git` program is not necessary.
///
/// Functions of libgit2 block the thread. Those that use the network run in
/// another isolate, and others are fast.
class Libgit2Backend implements GitBackend {
  static const String _remote = 'origin';

  /// Returns how to sign in. It is called before every connection.
  final Future<GitAccess> Function() access;

  /// Without it, only servers from "~/.ssh/known_hosts" are trusted.
  final HostKeys? hostKeys;

  /// How long one connection can work, because changes of tasks wait for it.
  final Duration timeout;

  final Map<String, String> environment;

  Libgit2Backend({
    required this.access,
    this.hostKeys,
    this.timeout = const Duration(minutes: 1),
    Map<String, String>? environment,
  }) : environment = environment ?? Platform.environment;

  @override
  Future<String?> rootOf(String directory) async {
    final String path;
    try {
      path = Repository.discover(startPath: directory);
    } on LibGit2Error {
      return null;
    }
    return _use(path, (repo) {
      if (repo.isBare) throw SyncException('$path has no files');
      return Directory(repo.workdir).resolveSymbolicLinksSync();
    });
  }

  @override
  Future<String?> headOf(String root) => _use(root, _headOf);

  static String? _headOf(Repository repo) => _find(() => repo.head.target.sha);

  @override
  Future<String?> branchOf(String root) => _use(root, _branchOf);

  // The current branch can have no commits, and then there is no reference.
  static String? _branchOf(Repository repo) {
    const prefix = 'ref: refs/heads/';
    final head = File(p.join(repo.path, 'HEAD')).readAsStringSync().trim();
    return head.startsWith(prefix) ? head.substring(prefix.length) : null;
  }

  @override
  Future<String?> upstreamOf(String root) => _use(root, (repo) {
    final branch = _branchOf(repo);
    if (branch == null) return null;
    return _find(
      () => Branch.lookup(repo: repo, name: branch).upstream.target.sha,
    );
  });

  @override
  Future<String?> receivedCommit(String root, String branch) => _use(
    root,
    (repo) => _find(
      () => Reference.nameToId(
        repo: repo,
        refName: 'refs/remotes/$_remote/$branch',
      ).sha,
    ),
  );

  @override
  Future<List<String>> conflictsOf(String root) => _use(root, (repo) {
    final conflicts = repo.index.conflicts.keys.toList();
    if (conflicts.isEmpty && repo.state != GitRepositoryState.none) {
      throw SyncException('Finish the merge or the rebase in $root first');
    }
    return conflicts;
  });

  @override
  Future<bool> hasChanges(String root, Iterable<String> names) async {
    final head = await headOf(root);
    for (final name in names) {
      final file = File(_pathOf(root, name));
      final text = await file.exists() ? await file.readAsString() : null;
      if (text != (head == null ? null : await read(root, head, name))) {
        return true;
      }
    }
    return false;
  }

  @override
  Future<(int, int)> compare(String root, String first, String second) =>
      _use(root, (repo) {
        final [ahead, behind] = repo.aheadBehind(
          local: repo[first],
          upstream: repo[second],
        );
        return (ahead, behind);
      });

  @override
  Future<String?> mergeBaseOf(String root, String first, String second) => _use(
    root,
    (repo) => _find(() => Merge.base(repo, repo[first], repo[second]).sha),
  );

  @override
  Future<Set<String>> changedFiles(String root, String base, String head) =>
      _use(root, (repo) {
        final walker = RevWalk(repo)
          ..push(repo[head])
          ..hide(repo[base]);
        return {
          for (final commit in walker.walk())
            for (final parent in commit.parents)
              ..._changesOf(repo, _treeOf(repo, parent.sha), commit.tree),
        };
      });

  @override
  Future<List<String>> filesOf(String root, String commit) =>
      _use(root, (repo) => _entriesOf(_treeOf(repo, commit)).keys.toList());

  @override
  Future<String?> read(String root, String commit, String name) =>
      _use(root, (repo) {
        final oid = _entriesOf(_treeOf(repo, commit))[name]?.oid;
        if (oid == null) return null;
        try {
          return utf8.decode(Blob.lookup(repo: repo, oid: oid).contentBytes);
        } on FormatException catch (error) {
          throw SyncException('$name is not in UTF-8', cause: error.message);
        }
      });

  @override
  Future<String> createCommit(
    String root, {
    required String? parent,
    required Map<String, String> files,
    required String message,
  }) => _use(root, (repo) {
    final base = parent == null
        ? Tree.lookup(repo: repo, oid: Index.newInMemory().writeTree(repo))
        : _treeOf(repo, parent);
    final tree = Tree.createUpdated(
      repo: repo,
      baseline: base,
      updates: [
        for (final MapEntry(key: name, value: text) in files.entries)
          TreeUpdate.upsert(
            path: name,
            oid: _writeBlob(repo, text),
            filemode: GitFilemode.blob,
          ),
      ],
    );
    if (parent != null && tree.oid == base.oid) return parent;

    // The library can create a commit only together with a reference.
    const name = 'refs/tasukami/commit';
    void deleteReference() {
      if (Reference.list(repo).contains(name)) {
        Reference.delete(repo: repo, name: name);
      }
    }

    deleteReference(); // The application could be killed before.
    final signature = repo.defaultSignature;
    final commit = Commit.create(
      repo: repo,
      updateRef: name,
      author: signature,
      committer: signature,
      message: '$message\n',
      tree: tree,
      parents: [
        if (parent != null) Commit.lookup(repo: repo, oid: repo[parent]),
      ],
    ).sha;
    deleteReference();
    return commit;
  });

  // Blob.create of git2dart 0.5.6 cuts a text with characters that are not in
  // ASCII, because it uses the length of a string instead of bytes.
  static Oid _writeBlob(Repository repo, String text) {
    final stream = Blob.createFromStream(repo: repo)..writeString(text);
    return Blob.createFromStreamCommit(stream);
  }

  @override
  Future<void> checkUpdate(
    String root, {
    required String from,
    required String to,
    required Set<String> names,
  }) => _use(root, (repo) {
    final old = _entriesOf(_treeOf(repo, from));
    final staged = {for (final entry in repo.index) entry.path: entry.oid.sha};
    for (final name in _othersOf(repo, from, to, names)) {
      final expected = old[name]?.oid.sha;
      final path = _pathOf(root, name);
      final hasFile =
          FileSystemEntity.typeSync(path, followLinks: false) !=
          FileSystemEntityType.notFound;
      final isSame = expected == null
          ? !hasFile
          : hasFile && repo.hashFile(path: path).sha == expected;
      if (!isSame || staged[name] != expected) {
        throw SyncException(
          'Commit or remove changes of other files in $root first',
          cause: name,
        );
      }
    }
  });

  @override
  Future<void> update(
    String root, {
    required String from,
    required String to,
    required Set<String> names,
  }) => _use(root, (repo) {
    final others = _othersOf(repo, from, to, names);
    if (others.isNotEmpty) {
      Checkout.commit(
        repo: repo,
        commit: Commit.lookup(repo: repo, oid: repo[to]),
        strategy: const {GitCheckout.safe, GitCheckout.disablePathspecMatch},
        paths: others,
      );
    }
    final received = Index.newInMemory()..readTree(_treeOf(repo, to));
    final index = repo.index;
    for (final entry in received) {
      if (names.contains(entry.path)) index.add(entry);
    }
    index.write();
    Reference.createMatching(
      repo: repo,
      name: 'refs/heads/${_branchOf(repo)}',
      target: repo[to],
      currentTarget: repo[from],
      force: true,
      logMessage: 'tasukami: synchronize',
    );
  });

  @override
  Future<void> fetch(String root) async {
    final (remote, address) = await _use(root, (repo) {
      final branch = _branchOf(repo);
      final name = branch == null
          ? null
          : _find(() => Branch.lookup(repo: repo, name: branch).upstreamRemote);
      return _addressOf(repo, name ?? _remote);
    });
    await _connect('fetch', address, _fetchTask(root, remote));
  }

  // Tasks for another isolate must not capture this object.
  static _Task<void> _fetchTask(String root, String remote) =>
      (url, callbacks) => _open(root, (repo) {
        (Remote.lookup(
          repo: repo,
          name: remote,
        )..url = url).fetch(callbacks: callbacks);
      });

  @override
  Future<void> push(String root, String commit, {String? branch}) async {
    final (remote, address, target) = await _use(root, (repo) {
      if (branch != null) {
        final (name, address) = _addressOf(repo, _remote);
        return (name, address, 'refs/heads/$branch');
      }
      final current = Branch.lookup(repo: repo, name: _branchOf(repo)!);
      final (name, address) = _addressOf(repo, current.upstreamRemote);
      return (name, address, current.upstreamMerge);
    });
    await _connect('push', address, _pushTask(root, remote, commit, target));
  }

  static _Task<void> _pushTask(
    String root,
    String remote,
    String commit,
    String target,
  ) =>
      (url, callbacks) => _open(root, (repo) {
        String? rejection;
        (Remote.lookup(repo: repo, name: remote)..pushUrl = url).push(
          refspecs: ['$commit:$target'],
          callbacks: Callbacks(
            credentials: callbacks.credentials,
            certificateCheck: callbacks.certificateCheck,
            // This is the only way to know that the server refused it.
            pushUpdateReference: (name, message) {
              if (message.isNotEmpty) rejection = message;
            },
          ),
        );
        if (rejection case final message?) throw _Failure(message);
      });

  static (String, String) _addressOf(Repository repo, String remote) =>
      (remote, Remote.lookup(repo: repo, name: remote).url);

  @override
  Future<bool> hasAuthor(String directory) async {
    final root = await rootOf(directory);
    bool isKnown(Config config) => [
      'user.name',
      'user.email',
    ].every((name) => _find(() => config[name].value)?.isNotEmpty ?? false);
    return root == null
        ? isKnown(Config.open())
        : _use(root, (repo) => isKnown(repo.config));
  }

  @override
  Future<void> setAuthor(String root, GitAuthor author) => _use(root, (repo) {
    repo.config
      ..['user.name'] = author.name
      ..['user.email'] = author.email;
  });

  @override
  Future<String?> addressOf(String root) => _use(
    root,
    (repo) => repo.remotes.contains(_remote)
        ? Remote.lookup(repo: repo, name: _remote).url
        : null,
  );

  @override
  Future<void> addRemote(String root, String address) => _use(
    root,
    (repo) => Remote.create(repo: repo, name: _remote, url: address),
  );

  @override
  Future<void> removeRemote(String root) =>
      _use(root, (repo) => Remote.delete(repo: repo, name: _remote));

  @override
  Future<GitBranches> branchesOf(String directory, String address) =>
      _withTemporary(
        (path) => _connect('ls-remote', address, _branchesTask(path)),
      );

  static _Task<GitBranches> _branchesTask(String root) =>
      (url, callbacks) => _open(root, (repo) {
        const prefix = 'refs/heads/';
        final remote = _remoteFor(repo, url);
        String? main;
        final commits = <String, String>{};
        for (final reference in remote.ls(callbacks: callbacks)) {
          if (reference.name == 'HEAD' && reference.symRef.startsWith(prefix)) {
            main = reference.symRef.substring(prefix.length);
          } else if (reference.name.startsWith(prefix)) {
            commits[reference.name.substring(prefix.length)] =
                reference.oid.sha;
          }
        }
        return (main: main, commits: commits);
      });

  @override
  Future<T> withRemote<T>(
    String address,
    String branch,
    Future<T> Function(String root, String commit) action,
  ) => _withTemporary((path) async {
    final commit = await _connect(
      'fetch',
      address,
      _receiveTask(path, 'refs/heads/$branch'),
    );
    return action(path, commit);
  });

  static _Task<String> _receiveTask(String root, String reference) =>
      (url, callbacks) => _open(root, (repo) {
        _remoteFor(
          repo,
          url,
        ).fetch(refspecs: ['+$reference:$reference'], callbacks: callbacks);
        return Reference.nameToId(repo: repo, refName: reference).sha;
      });

  // The repository is the same for all attempts to sign in.
  static Remote _remoteFor(Repository repo, String url) =>
      repo.remotes.contains(_remote)
      ? (Remote.lookup(repo: repo, name: _remote)..url = url)
      : Remote.create(repo: repo, name: _remote, url: url);

  /// Calls [action] with a path to a new repository, which is deleted later.
  static Future<T> _withTemporary<T>(
    Future<T> Function(String path) action,
  ) async {
    final directory = await Directory.systemTemp.createTemp('tasukami_git_');
    try {
      _guard(() => Repository.init(path: directory.path, bare: true).free());
      return await action(directory.path);
    } finally {
      await directory.delete(recursive: true);
    }
  }

  @override
  Future<void> create(String directory, String branch) async => _guard(
    () => Repository.init(path: directory, initialHead: branch).free(),
  );

  @override
  Future<bool> isIndexEmpty(String root) =>
      _use(root, (repo) => repo.index.isEmpty);

  @override
  Future<void> start(String root, String branch, String commit) =>
      _use(root, (repo) {
        final name = 'refs/heads/$branch';
        Reference.create(repo: repo, name: name, target: repo[commit]);
        repo.setHead(name);
        repo.index
          ..readTree(_treeOf(repo, commit))
          ..write();
        Checkout.head(
          repo: repo,
          strategy: const {GitCheckout.safe, GitCheckout.recreateMissing},
        );
      });

  @override
  Future<void> setUpstream(String root, String branch) => _use(
    root,
    (repo) => Branch.lookup(
      repo: repo,
      name: _branchOf(repo)!,
    ).setUpstream('$_remote/$branch'),
  );

  @override
  Future<String> excludePathOf(String root) =>
      _use(root, (repo) => p.join(repo.commonDir, 'info', 'exclude'));

  /// Tries every way to sign in until [task] succeeds.
  Future<T> _connect<T>(String name, String address, _Task<T> task) async {
    final List<GitLogin> logins;
    try {
      logins = await loginsOf(address, await access(), environment);
    } on FileSystemException catch (error) {
      throw SyncException('${error.message}: ${error.path}');
    }
    if (logins.isEmpty) {
      throw SyncException('Choose an SSH key for $address in the settings');
    }
    String? message;
    var isUnknownHost = false;
    for (final login in logins) {
      Future<_Result<T>> start(String? trusted) =>
          _start(login, trusted, task).timeout(
            timeout,
            onTimeout: () => throw SyncException(
              'git $name did not finish in ${timeout.inSeconds} s',
            ),
          );
      final host = hostOf(login.url);
      var (result, failure, unknown) = await start(
        host == null ? null : hostKeys?.fingerprintOf(host),
      );
      if ((host, hostKeys, unknown) case (
        final host?,
        final hostKeys?,
        final fingerprint?,
      )) {
        if (!await hostKeys.confirm(host, fingerprint)) {
          throw SyncException('The server $host is not trusted');
        }
        (result, failure, _) = await start(fingerprint);
      }
      if (failure == null) return result as T;
      // The first way is the main one, so its error is more useful.
      message ??= failure;
      isUnknownHost |= unknown != null && hostKeys == null;
    }
    throw SyncException(
      isUnknownHost
          ? 'The server is not in ~/.ssh/known_hosts. Connect to it once with '
                'ssh and check its key'
          : 'git $name failed: $message',
    );
  }

  static Future<_Result<T>> _start<T>(
    GitLogin login,
    String? trusted,
    _Task<T> task,
  ) => Isolate.run(() {
    final (:url, :user, :key, :token) = login;
    // libgit2 for iOS in git2dart_binaries 1.14.1 can read keys only from
    // files. This directory is private and exists only while connecting.
    Directory? keyDirectory;
    String write(String name, String text) {
      final directory = keyDirectory ??= Directory.systemTemp.createTempSync(
        'tasukami_key_',
      );
      final file = File(p.join(directory.path, name))..writeAsStringSync(text);
      return file.path;
    }

    String? unknown;
    try {
      final credentials = switch ((user, key, token)) {
        (null, _, _) => null,
        (final user?, _, final token?) => UserPass(
          username: user,
          password: token,
        ),
        (final user?, final key?, _) when Platform.isIOS => Keypair(
          username: user,
          pubKey: write('key.pub', publicKeyOf(key.text)),
          privateKey: write('key', key.text),
          passPhrase: key.passphrase,
        ),
        (final user?, final key?, _) => KeypairFromMemory(
          username: user,
          pubKey: '',
          privateKey: key.text,
          passPhrase: key.passphrase,
        ),
        (final user?, _, _) => KeypairFromAgent(user),
      };
      bool check(
        GitCertificate certificate,
        String host, {
        required bool valid,
      }) {
        final hash = certificate.hostkey?.sha256;
        if (valid || hash == null) return valid;
        // The same format as in `ssh`.
        final text = base64.encode(hash).replaceAll('=', '');
        final fingerprint = 'SHA256:$text';
        if (fingerprint == trusted) return true;
        unknown = fingerprint;
        return false;
      }

      final callbacks = Callbacks(
        credentials: credentials,
        certificateCheck: check,
      );
      return (task(url, callbacks), null, null);
    } on _Failure catch (error) {
      // libssh2 has the same message for all problems with a key.
      final message = error.message.contains('private key file')
          ? 'the SSH key cannot be read. Its passphrase is missing or wrong, '
                'or the key is damaged'
          : error.message;
      return (null, message, unknown);
    } on FormatException catch (error) {
      return (null, error.message, null);
    } finally {
      keyDirectory?.deleteSync(recursive: true);
    }
  });

  static String _pathOf(String root, String name) =>
      p.joinAll([root, ...name.split('/')]);

  static Tree _treeOf(Repository repo, String commit) =>
      Commit.lookup(repo: repo, oid: repo[commit]).tree;

  static Map<String, IndexEntry> _entriesOf(Tree tree) {
    final index = Index.newInMemory()..readTree(tree);
    return {for (final entry in index) entry.path: entry};
  }

  static Set<String> _changesOf(Repository repo, Tree first, Tree second) {
    final before = _entriesOf(first);
    final after = _entriesOf(second);
    return {
      for (final name in {...before.keys, ...after.keys})
        if (before[name]?.oid != after[name]?.oid ||
            before[name]?.mode != after[name]?.mode)
          name,
    };
  }

  /// Returns changed files, except for [names].
  static List<String> _othersOf(
    Repository repo,
    String from,
    String to,
    Set<String> names,
  ) => _changesOf(
    repo,
    _treeOf(repo, from),
    _treeOf(repo, to),
  ).difference(names).toList();

  static Future<T> _use<T>(
    String path,
    T Function(Repository repo) action,
  ) async => _guard(() => _open(path, action));

  static T _open<T>(String path, T Function(Repository repo) action) {
    final repo = Repository.open(path);
    try {
      return action(repo);
    } on LibGit2Error catch (error) {
      // The message is kept by libgit2 only until the next call.
      throw _Failure(error.message);
    } finally {
      repo.free();
    }
  }

  static T _guard<T>(T Function() action) {
    try {
      return action();
    } on LibGit2Error catch (error) {
      throw SyncException('Git failed: ${error.message}');
    } on _Failure catch (error) {
      throw SyncException('Git failed: ${error.message}');
    }
  }

  /// Returns `null` if there is no such object.
  static T? _find<T>(T Function() action) {
    try {
      return action();
    } on LibGit2Error {
      return null;
    }
  }
}

/// A value, or a message about an error with the fingerprint of the server if it
/// is unknown.
typedef _Result<T> = (T?, String?, String?);

typedef _Task<T> = T Function(String url, Callbacks callbacks);

/// Unlike [LibGit2Error], can be sent from another isolate.
class _Failure implements Exception {
  final String message;

  const _Failure(this.message);
}
