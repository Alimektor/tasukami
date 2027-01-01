import 'dart:io';

import 'package:tasukami_core/tasukami_core.dart';

/// Returns the text of [error] for the user.
String messageOf(Object error) => switch (error) {
  TaskConflictException(:final message) => message,
  ArgumentError(:final message) => 'Invalid task: $message',
  ConfigException(:final message) => message,
  SyncException(:final message, :final cause) =>
    cause is String && cause.isNotEmpty ? '$message ($cause)' : message,
  FormatException(:final message) => message,
  FileSystemException(:final path, :final message, :final osError) =>
    'Cannot access ${path ?? 'a file'}: ${osError?.message ?? message}',
  _ => '$error',
};
