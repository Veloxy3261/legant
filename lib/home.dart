// lib/home.dart

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Impor dari file-file Anda
import 'models/helm.dart';
import 'product_card.dart'; 
import 'login.dart';
import 'user_profile_screen.dart';
import 'company_profile_screen.dart';
import 'cart_screen.dart';
import 'feedback_screen.dart'; 

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0; 
  
  static const Color primaryColor = Colors.black;
  static const Color secondaryColor = Color(0xFF333333);
  static const Color accentColor = Color(0xFFFFD700);
  static const Color cardColor = Color(0xFF1A1A1A);

  static final List<Widget> _widgetOptions = <Widget>[
    _KatalogPage(accentColor: accentColor),
    CartScreen(), 
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _handleLogout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cart_items');
      await prefs.remove('userId');
      await prefs.remove('userName');
      await prefs.remove('userEmail');
      await prefs.remove('profileImagePath');

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
          (Route<dynamic> route) => false,
        );
      }
    } catch (e) {
      debugPrint('Failed to logout: $e');
    }
  }

  String _getAppBarTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'Legant Catalog';
      case 1:
        return 'Keranjang Saya';
      default:
        return 'Legant';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: secondaryColor,
      appBar: AppBar(
        title: Text(
          _getAppBarTitle(),
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            color: accentColor,
          ),
        ),
        backgroundColor: primaryColor,
        centerTitle: true,
      ),
      drawer: Drawer(
        backgroundColor: cardColor,
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            DrawerHeader(
              decoration: BoxDecoration(color: primaryColor),
              child: Text(
                'Legant Menu',
                style: GoogleFonts.poppins(
                  color: accentColor,
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ListTile(
              leading: Icon(Icons.person, color: Colors.white),
              title: Text('Profil Pengguna', style: GoogleFonts.poppins(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => UserProfileScreen()));
              },
            ),
            ListTile(
              leading: Icon(Icons.business, color: Colors.white),
              title: Text('Profil Perusahaan', style: GoogleFonts.poppins(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => CompanyProfileScreen()));
              },
            ),
            Divider(color: Colors.grey[700]),
            ListTile(
              leading: Icon(Icons.feedback, color: accentColor),
              title: Text('Kesan dan Pesan', style: GoogleFonts.poppins(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const FeedbackScreen()));
              },
            ),
            Divider(color: Colors.grey[700]),
            ListTile(
              leading: Icon(Icons.logout, color: Colors.redAccent),
              title: Text('Logout', style: GoogleFonts.poppins(color: Colors.redAccent)),
              onTap: _handleLogout,
            ),
          ],
        ),
      ),
      body: Center(
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: 'Keranjang',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: accentColor,
        unselectedItemColor: Colors.grey[600],
        backgroundColor: primaryColor,
        onTap: _onItemTapped,
      ),
    );
  }
}

// =======================================================
// Halaman Katalog (_KatalogPage)
// =======================================================

class _KatalogPage extends StatefulWidget {
  final Color accentColor;
const _KatalogPage({required this.accentColor});  
  @override
  State<_KatalogPage> createState() => _KatalogPageState();
}

class _KatalogPageState extends State<_KatalogPage> {
  late Future<List<Helm>> _helmetsFuture;
  List<Helm> _allHelmets = [];
  String _searchQuery = '';

  final Color primaryColor = Colors.black;
  final Color secondaryColor = const Color(0xFF333333);
  late final Color accentColor;
  final Color cardColor = const Color(0xFF1A1A1A);

  @override
  void initState() {
    super.initState();
    accentColor = widget.accentColor;
    _helmetsFuture = _fetchHelmets();
  }

  // --- MODIFIKASI: Menyesuaikan _fetchHelmets ---
  Future<List<Helm>> _fetchHelmets() async {
    try {
      final response = await http.get(
        // URL Anda dari chat
        Uri.parse('https://coloria.biz.id/api/getHelm.php'), 
      );
      if (response.statusCode == 200) {
        // PERBAIKAN: Membaca struktur JSON baru
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        
        // Cek status dari API
        if (responseData['status'] == 'success') {
          // Ambil list dari dalam key 'data'
          final List<dynamic> data = responseData['data']; 
          _allHelmets = data.map((json) => Helm.fromJson(json)).toList();
          return _allHelmets;
        } else {
          // Tampilkan pesan error dari API
          throw Exception('API Gagal: ${responseData['message']}');
        }
      } else {
        throw Exception('Gagal memuat data helm (Status: ${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Gagal memuat data helm: $e');
    }
  }

  // --- MODIFIKASI: Menyesuaikan _runFilter ---
  List<Helm> _runFilter(String query) {
    if (query.isEmpty) {
      return _allHelmets;
    } else {
      return _allHelmets
          .where((helm) =>
              // PERBAIKAN: Menggunakan 'nama_helm' dari model baru
              helm.nama_helm.toLowerCase().contains(query.toLowerCase())) 
          .toList();
    }
  }

  Widget _buildSearchBox() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
        style: GoogleFonts.poppins(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Cari helm...',
          hintStyle: GoogleFonts.poppins(color: Colors.grey[400]),
          prefixIcon: Icon(Icons.search, color: accentColor),
          filled: true,
          fillColor: cardColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.0),
            borderSide: BorderSide(color: accentColor, width: 2),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildSearchBox(),
        Expanded(
          child: FutureBuilder<List<Helm>>(
            future: _helmetsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator(color: accentColor));
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error: ${snapshot.error}',
                    style: GoogleFonts.poppins(color: Colors.redAccent),
                  ),
                );
              }
              if (snapshot.hasData) {
                final filteredHelms = _runFilter(_searchQuery);

                if (filteredHelms.isEmpty) {
                  return Center(
                    child: Text(
                      _searchQuery.isEmpty 
                        ? 'Data helm kosong.'
                        : 'Helm tidak ditemukan.',
                      style: GoogleFonts.poppins(color: accentColor),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.fromLTRB(8.0, 0, 8.0, 8.0),
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10.0,
                      mainAxisSpacing: 10.0,
                      childAspectRatio: 0.65, 
                    ),
                    itemCount: filteredHelms.length,
                    itemBuilder: (context, index) {
                      final helm = filteredHelms[index];
                      return ProductCard(helm: helm, accentColor: accentColor);
                    },
                  ),
                );
              } else {
                return Center(
                  child: Text(
                    'Memuat...',
                    style: GoogleFonts.poppins(color: accentColor),
                  ),
                );
              }
            },
          ),
        ),
      ],
    );
  }
}