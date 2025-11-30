// lib/models/helm.dart

class Helm {
  // --- MODIFIKASI: Menyesuaikan nama properti ---
  final int id;
  final String nama_helm;
  final int harga;
  final String ukuran;
  final int stok;
  final String deskripsi;
  final String gambar; // Nama properti diubah dari imageUrl

  Helm({
    required this.id,
    required this.nama_helm,
    required this.harga,
    required this.ukuran,
    required this.stok,
    required this.deskripsi,
    required this.gambar,
  });

  // --- MODIFIKASI: Menyesuaikan factory 'fromJson' ---
  factory Helm.fromJson(Map<String, dynamic> json) {
    return Helm(
      // 'id' di PHP sudah (int)
      id: json['id'],
      nama_helm: json['nama_helm'],
      // 'harga' di PHP sudah (int)
      harga: json['harga'],
      ukuran: json['ukuran'],
      // 'stok' di PHP sudah (int)
      stok: json['stok'],
      deskripsi: json['deskripsi'],
      gambar: json['gambar'],
    );
  }

  // --- MODIFIKASI: Menyesuaikan 'toJson' untuk SharedPreferences ---
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama_helm': nama_helm,
      'harga': harga,
      'ukuran': ukuran,
      'stok': stok,
      'deskripsi': deskripsi,
      'gambar': gambar,
    };
  }
}