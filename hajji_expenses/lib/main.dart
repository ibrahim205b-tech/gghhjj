import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'app.dart';
import 'data/database.dart';
import 'domain/services/app_services.dart';
import 'presentation/providers.dart';

Future<AppServices> openServices() async {
  final dbPath = p.join(await getDatabasesPath(), 'alhajji_expenses.db');
  final db = await openAppDatabase(databaseFactory, dbPath, nowIso: DateTime.now().toUtc().toIso8601String());
  return AppServices(db);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await openServices();
  bootState = AppState(
    services: services,
    user: null,
    settings: await services.settings.load(),
    setUp: await services.auth.isSetUp(),
    version: 0,
    printer: await AppController.loadPrinter(),
  );
  runApp(const ProviderScope(child: AlHajjiApp()));
}
