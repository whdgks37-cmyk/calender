import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:our_calendar/app/our_calendar_app.dart';
import 'package:our_calendar/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const OurCalendarApp());
}
