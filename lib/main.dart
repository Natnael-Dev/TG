import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/media.dart';
import 'data/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Media.init();
  final prefs = await SharedPreferences.getInstance();
  runApp(TgApp(store: AppStore(prefs: prefs)));
}
