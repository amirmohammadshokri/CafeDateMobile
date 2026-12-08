import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'app/configuration/app_configuration.dart';

void bootstrap() {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfiguration.validate();
  runApp(const ProviderScope(child: CafeDateApp()));
}
