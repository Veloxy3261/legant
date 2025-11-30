// lib/models/feedback_message.dart

class FeedbackMessage {
  final String idFeedback;
  final String text;
  final String timestamp;
  final String idUser;
  final String namaUser;
  final String fotoUser;

  FeedbackMessage({
    required this.idFeedback,
    required this.text,
    required this.timestamp,
    required this.idUser,
    required this.namaUser,
    required this.fotoUser,
  });

  // Mengubah JSON dari API 'get_feedback.php'
  factory FeedbackMessage.fromJson(Map<String, dynamic> json) {
    return FeedbackMessage(
      idFeedback: json['id_feedback'] ?? '',
      text: json['text'] ?? 'Tidak ada pesan',
      timestamp: json['timestamp'] ?? '',
      idUser: json['id_user'] ?? '',
      namaUser: json['nama_user'] ?? 'User Anonim',
      fotoUser: json['foto_user'] ?? 'default.png', 
    );
  }

  // Mendapatkan URL foto lengkap
  String get fullFotoUrl {
    if (fotoUser.startsWith('http') || fotoUser == 'default.png') {
      return fotoUser;
    }
    // Asumsi path uploads Anda, sesuaikan jika perlu
    return 'https://coloria.biz.id/uploads/$fotoUser'; 
  }
}