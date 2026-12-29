import 'dart:convert';
import 'dart:io';

import 'package:git2dart/git2dart.dart';
import 'package:git2dart_binaries/git2dart_binaries.dart' show LibGit2Error;
import 'package:path/path.dart' as p;
import 'package:tasukami/git_connection.dart';
import 'package:tasukami_core/tasukami_core.dart';
import 'package:tasukami_git/tasukami_git.dart';

/// A commit for the user: the first line of its message, who made it and when.
typedef GitCommit = ({String id, String title, String author, DateTime time});

/// Uses libgit2, so the `git` program is not necessary.
///
/// Functions of libgit2 block the thread. Those that use the network run in
/// another isolate, and others are fast.
class Libgit2Backend implements GitBackend {
  static const String _remote = 'origin';

  final GitConnection connection;

  const Libgit2Backend(this.connection);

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

  /// Returns the last [count] commits of the current branch, the newest first.
  /// It is only for the user, so it is not a part of [GitBackend].
  static Future<List<GitCommit>> lastCommits(String root, int count) =>
      _use(root, (repo) {
        final head = _headOf(repo);
        if (head == null) return const [];
        final walker = RevWalk(repo)
          ..sorting(const {GitSort.topological, GitSort.time})
          ..push(repo[head]);
        return [
          for (final commit in walker.walk(limit: count))
            (
              id: commit.oid.sha,
              title: commit.summary,
              author: commit.author.name,
              time: DateTime.fromMillisecondsSinceEpoch(commit.time * 1000),
            ),
        ];
      });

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
    await connection.run('fetch', address, _fetchTask(root, remote));
  }

  // Tasks for another isolate must not capture this object.
  static GitTask<void> _fetchTask(String root, String remote) =>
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
    await connection.run(
      'push',
      address,
      _pushTask(root, remote, commit, target),
    );
  }

  static GitTask<void> _pushTask(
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
        if (rejection case final message?) throw GitFailure(message);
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
        (path) => connection.run('ls-remote', address, _branchesTask(path)),
      );

  static GitTask<GitBranches> _branchesTask(String root) =>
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
    final commit = await connection.run(
      'fetch',
      address,
      _receiveTask(path, 'refs/heads/$branch'),
    );
    return action(path, commit);
  });

  static GitTask<String> _receiveTask(String root, String reference) =>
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
      throw GitFailure(error.message);
    } finally {
      repo.free();
    }
  }

  static T _guard<T>(T Function() action) {
    try {
      return action();
    } on LibGit2Error catch (error) {
      throw SyncException('Git failed: ${error.message}');
    } on GitFailure catch (error) {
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
