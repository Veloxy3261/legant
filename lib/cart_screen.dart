// lib/cart_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; 
import 'dart:convert';
import 'models/cart_item.dart';
import 'checkout_page.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  List<CartItem> _cartItems = [];
  bool _isLoading = true;
  double _totalPrice = 0.0;

  // Tema warna
  final Color primaryColor = Colors.black;
  final Color secondaryColor = const Color(0xFF333333);
  final Color accentColor = const Color(0xFFFFD700);
  final Color cardColor = const Color(0xFF1A1A1A);

  // Format mata uang
  final formatCurrency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _loadCartItems();
  }

  Future<void> _loadCartItems() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? cartString = prefs.getString('cart_items');
    
    List<CartItem> loadedItems = [];
    if (cartString != null) {
      final List<dynamic> cartJson = jsonDecode(cartString);
      loadedItems = cartJson.map((json) => CartItem.fromJson(json)).toList();
    }
    
    setState(() {
      _cartItems = loadedItems;
      _calculateTotal();
      _isLoading = false;
    });
  }

  Future<void> _saveCartItems() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String cartString = jsonEncode(_cartItems.map((item) => item.toJson()).toList());
    await prefs.setString('cart_items', cartString);
  }

  void _calculateTotal() {
    double total = 0;
    for (var item in _cartItems) {
      total += item.helm.harga * item.quantity;
    }
    setState(() {
      _totalPrice = total;
    });
  }

  void _updateQuantity(int index, int newQuantity) {
    setState(() {
      if (newQuantity <= 0) {
        _cartItems.removeAt(index);
      } else {
        _cartItems[index].quantity = newQuantity;
      }
      _calculateTotal();
      _saveCartItems(); // Simpan perubahan
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: accentColor));
    }

    if (_cartItems.isEmpty) {
      return Center(
        child: Text(
          'Keranjang Anda kosong.',
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 18),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: _cartItems.length,
            itemBuilder: (context, index) {
              final item = _cartItems[index];
              return _buildCartItemCard(item, index);
            },
          ),
        ),
        // Pastikan ini dipanggil di dalam 'Column'
        _buildCheckoutButton(context),
      ],
    );
  }

  // --- FUNGSI HELPER (Harus ada di dalam '_CartScreenState') ---

  Widget _buildCartItemCard(CartItem item, int index) {
    return Card(
      color: cardColor,
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Image.network(
              item.helm.gambar, // Menggunakan 'gambar'
              width: 80,
              height: 80,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => 
                  Container(
                    width: 80, height: 80, color: secondaryColor, 
                    child: Icon(Icons.motorcycle, color: accentColor)
                  ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.helm.nama_helm, // Menggunakan 'nama_helm'
                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatCurrency.format(item.helm.harga), // Menggunakan 'harga'
                    style: GoogleFonts.poppins(color: accentColor, fontSize: 14),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.remove_circle_outline, color: Colors.grey[400]),
                  onPressed: () => _updateQuantity(index, item.quantity - 1),
                ),
                Text(
                  '${item.quantity}',
                  style: GoogleFonts.poppins(fontSize: 16, color: Colors.white),
                ),
                IconButton(
                  icon: Icon(Icons.add_circle_outline, color: accentColor),
                  onPressed: () => _updateQuantity(index, item.quantity + 1),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckoutButton(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: primaryColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(77), // ~30% opacity
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Harga:',
                style: GoogleFonts.poppins(fontSize: 18, color: Colors.grey[400]),
              ),
              Text(
                formatCurrency.format(_totalPrice), 
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CheckoutPage(totalPrice: _totalPrice),
                  ),
                );
              },
              child: Text(
                'Checkout',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

} // <-- INI ADALAH KURUNG KURAWAL PENUTUP KELAS '_CartScreenState'