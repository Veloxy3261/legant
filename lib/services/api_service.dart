// lib/services/api_service.dart

import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/feedback_message.dart'; // Impor ini sekarang akan BERHASIL

class ApiService {
  // Base URL dari API Anda
  static const String _apiBaseUrl = 'https://coloria.biz.id/api';

  // Fungsi untuk mengambil semua pesan
  Future<List<FeedbackMessage>> getFeedback() async {
    final url = Uri.parse('$_apiBaseUrl/get_feedback.php');
    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        // Ini sekarang akan BERHASIL
        return data.map((json) => FeedbackMessage.fromJson(json)).toList();
      } else {
        throw Exception('Gagal memuat pesan: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Terjadi kesalahan: ${e.toString()}');
    }
  }

  // Fungsi untuk mengirim pesan baru
  Future<void> postFeedback(String text) async {
    // Ambil ID user dari SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    final String? userId = prefs.getString('userId');

    if (userId == null) {
      throw Exception('User tidak login. Silakan login ulang.');
    }

    final url = Uri.parse('$_apiBaseUrl/post_feedback.php');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id_user': userId,
          'text': text,
        }),
      );

      final responseData = jsonDecode(response.body);
      if (responseData['status'] != 'success') {
        throw Exception(responseData['message'] ?? 'Gagal mengirim pesan');
      }
    } catch (e) {
      throw Exception('Terjadi kesalahan: ${e.toString()}');
    }
  }
}