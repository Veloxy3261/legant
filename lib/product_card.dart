// lib/product_card.dart

import 'package:flutter/material.dart'; 
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'models/helm.dart';
import 'product_detail.dart';

class ProductCard extends StatelessWidget {
  final Helm helm;
  final Color accentColor;

  const ProductCard({
    super.key,
    required this.helm,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    // Format mata uang
    final formatCurrency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(helm: helm),
          ),
        );
      },
      child: Card(
        color: const Color(0xFF1A1A1A), // cardColor
        elevation: 5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15.0),
          side: BorderSide(color: Colors.grey.withAlpha(51), width: 1), // 51 ~ 20% opacity
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- MODIFIKASI: Menggunakan helm.gambar ---
            Hero(
              tag: helm.id.toString(), // ID adalah int, ubah ke String
              child: Image.network(
                helm.gambar, // Menggunakan 'gambar' dari model baru
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 150,
                    width: double.infinity,
                    color: const Color(0xFF333333),
                    child: Icon(Icons.motorcycle, color: accentColor, size: 50),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- MODIFIKASI: Menggunakan helm.nama_helm ---
                  Text(
                    helm.nama_helm, // Menggunakan 'nama_helm'
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // --- MODIFIKASI: Menggunakan helm.harga ---
                  Text(
                    formatCurrency.format(helm.harga), // Menggunakan 'harga'
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}