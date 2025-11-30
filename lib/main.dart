// lib/main.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting('id_ID', null);

  // Cek session: apakah userId tersimpan di SharedPreferences?
  final prefs = await SharedPreferences.getInstance();
  final String? userId = prefs.getString('userId');

  final bool isLoggedIn = userId != null && userId.isNotEmpty;

  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;

  const MyApp({super.key, this.isLoggedIn = false});

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Colors.black;
    const Color secondaryColor = Color(0xFF333333); // Abu-abu gelap
    const Color accentColor = Color(0xFFFFD700); // Emas

    return MaterialApp(
      title: 'Legant Helmet Catalog',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: primaryColor,
        scaffoldBackgroundColor: secondaryColor,
        // Gunakan Poppins sebagai font default
        textTheme: GoogleFonts.poppinsTextTheme(
          Theme.of(context).textTheme.apply(
                bodyColor: Colors.white,
                displayColor: Colors.white,
              ),
        ),
        colorScheme: ColorScheme.fromSwatch(
          primarySwatch: Colors.grey,
          brightness: Brightness.dark,
          cardColor: secondaryColor,
        ).copyWith(
          secondary: accentColor, // Aksen Emas
        ),
        useMaterial3: true,
      ),
  home: isLoggedIn ? const HomeScreen() : const LoginPage(),
    );
  }
}