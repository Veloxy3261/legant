// lib/models/cart_item.dart

import 'helm.dart'; // Impor model Helm

class CartItem {
  final Helm helm; // Menggunakan objek Helm lengkap
  int quantity; // Dibuat non-final agar bisa diubah

  CartItem({
    required this.helm,
    required this.quantity,
  });

  // --- MODIFIKASI: Menambahkan 'fromJson' ---
  // Diperlukan untuk mengambil data dari SharedPreferences
  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      helm: Helm.fromJson(json['helm']), // Mengambil objek Helm
      quantity: json['quantity'],
    );
  }

  // --- MODIFIKASI: Menambahkan 'toJson' ---
  // Diperlukan untuk menyimpan data ke SharedPreferences
  Map<String, dynamic> toJson() {
    return {
      'helm': helm.toJson(), // Menyimpan seluruh objek Helm
      'quantity': quantity,
    };
  }
}