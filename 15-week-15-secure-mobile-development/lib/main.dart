import 'package:flutter/material.dart';
import 'package:testing_lab/repositories/task_repository.dart';
import 'package:testing_lab/screens/task_screen.dart';
import 'package:testing_lab/security/security_logger.dart';
import 'package:testing_lab/security/token_store.dart';
import 'package:testing_lab/services/telemetry_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TelemetryService.instance.initialize();
  SecurityLogger.auditEvent('app_initialized_secure_hardening');
  runApp(const TaskApp());
}

class TaskApp extends StatelessWidget {
  const TaskApp({super.key, this.repository, this.tokenStore});

  final TaskRepository? repository;
  final TokenStore? tokenStore;

  @override
  Widget build(BuildContext context) {
    final activeRepo = repository ?? InMemoryTaskRepository();
    final activeTokenStore = tokenStore ?? SecureTokenStore();

    return MaterialApp(
      title: 'Testing Lab - Manajemen Tugas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: TaskScreen(
        repository: activeRepo,
        tokenStore: activeTokenStore,
      ),
    );
  }
}
