import 'package:flutter/material.dart';
import 'package:running_trackerv2/pages/home_page.dart';
import 'package:running_trackerv2/database/database_instance.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = DatabaseInstance();
  await db.database(); // inisialisasi database
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Running Tracker",
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HomePage(),
    );
  }
}
