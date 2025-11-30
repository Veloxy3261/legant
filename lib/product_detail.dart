// lib/product_detail.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'models/helm.dart';
import 'models/cart_item.dart';

class ProductDetailScreen extends StatefulWidget {
  final Helm helm;

  const ProductDetailScreen({super.key, required this.helm});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  // Tema
  final Color primaryColor = Colors.black;
  final Color secondaryColor = const Color(0xFF333333);
  final Color accentColor = const Color(0xFFFFD700);
  final Color cardColor = const Color(0xFF1A1A1A);

  void _addToCart() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      
      final String? cartString = prefs.getString('cart_items');
      List<CartItem> cartItems = [];
      if (cartString != null) {
        final List<dynamic> cartJson = jsonDecode(cartString);
        cartItems = cartJson.map((json) => CartItem.fromJson(json)).toList();
      }

      int existingIndex = cartItems.indexWhere((item) => item.helm.id == widget.helm.id);

      if (existingIndex != -1) {
        cartItems[existingIndex].quantity++;
      } else {
        cartItems.add(CartItem(helm: widget.helm, quantity: 1));
      }

      final String newCartString = jsonEncode(cartItems.map((item) => item.toJson()).toList());
      await prefs.setString('cart_items', newCartString);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            // --- MODIFIKASI: Menggunakan helm.nama_helm ---
            content: Text('${widget.helm.nama_helm} ditambahkan ke keranjang!', style: GoogleFonts.poppins()),
            backgroundColor: accentColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menambahkan ke keranjang: ${e.toString()}', style: GoogleFonts.poppins()),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    // Format mata uang
    final formatCurrency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Scaffold(
      backgroundColor: secondaryColor,
      appBar: AppBar(
        // --- MODIFIKASI: Menggunakan helm.nama_helm ---
        title: Text(widget.helm.nama_helm, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        backgroundColor: primaryColor,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- MODIFIKASI: Menggunakan helm.gambar ---
            Hero(
              tag: widget.helm.id.toString(),
              child: Image.network(
                widget.helm.gambar, // Menggunakan 'gambar'
                width: double.infinity,
                height: 300,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 300,
                    width: double.infinity,
                    color: cardColor,
                    child: Icon(Icons.motorcycle, color: accentColor, size: 100),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- MODIFIKASI: Menggunakan helm.nama_helm ---
                  Text(
                    widget.helm.nama_helm, // Menggunakan 'nama_helm'
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // --- MODIFIKASI: Menggunakan helm.harga ---
                  Text(
                    formatCurrency.format(widget.helm.harga), // Menggunakan 'harga'
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // --- MODIFIKASI: Menampilkan 'ukuran' dan 'stok' ---
                  Text(
                    'Ukuran: ${widget.helm.ukuran}', // Menggunakan 'ukuran'
                    style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey[300]),
                  ),
                  Text(
                    'Stok: ${widget.helm.stok}', // Menggunakan 'stok'
                    style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey[300]),
                  ),
                  
                  const SizedBox(height: 20),
                  Divider(color: Colors.grey[700]),
                  const SizedBox(height: 20),
                  
                  Text(
                    'Deskripsi Produk',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // --- MODIFIKASI: Menggunakan helm.deskripsi ---
                  Text(
                    widget.helm.deskripsi, // Menggunakan 'deskripsi'
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      color: Colors.grey[300],
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(color: primaryColor),
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: accentColor,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: _addToCart,
          icon: Icon(Icons.add_shopping_cart, color: Colors.black),
          label: Text(
            'Tambah ke Keranjang',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
      ),
    );
  }
}