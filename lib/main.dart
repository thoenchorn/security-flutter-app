import 'package:flutter_security_app/app.dart';
import 'package:flutter_security_app/core/security/security_cubit.dart';
import 'package:flutter_security_app/core/security/security_preferences.dart';
import 'package:flutter_security_app/features/todos/data/datasources/todo_remote_data_source.dart';
import 'package:flutter_security_app/features/todos/data/repositories/todo_repository_impl.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final securityCubit = SecurityCubit(preferences: SecurityPreferences());
  await securityCubit.initialize();

  final client = http.Client();
  final remoteDataSource = TodoRemoteDataSourceImpl(client);
  final todoRepository = TodoRepositoryImpl(remoteDataSource);

  runApp(TodoApp(todoRepository: todoRepository, securityCubit: securityCubit));
}
