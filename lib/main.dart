import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tasukami/config.dart';
import 'package:tasukami/task_list_page.dart';
import 'package:tasukami_core/tasukami_core_io.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TasukamiApp(openStore: openDefaultStore));
}

/// Opens the same file as `tasu` on desktop, and TODO.txt in the private
/// directory of the application on mobile.
Future<TaskStore> openDefaultStore() async {
  if (Platform.isMacOS || Platform.isLinux || Platform.isWindows) {
    return FileTaskStore.fromPath(todoPathOf(Platform.environment));
  }
  final directory = await getApplicationSupportDirectory();
  return FileTaskStore.fromPath('${directory.path}/TODO.txt');
}

class TasukamiApp extends StatelessWidget {
  final Future<TaskStore> Function() openStore;

  const TasukamiApp({super.key, required this.openStore});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tasukami',
      theme: ThemeData(colorSchemeSeed: Colors.blue),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
      ),
      home: TaskListPage(openStore: openStore),
    );
  }
}
