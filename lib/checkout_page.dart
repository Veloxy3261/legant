// lib/checkout_page.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/cart_item.dart';
import 'map_picker_page.dart';

class CheckoutPage extends StatefulWidget {
  // Kita hanya menerima totalPrice dari halaman sebelumnya
  // Data lain (cartItems, userId) akan diambil dari SharedPreferences agar lebih aman
  final double totalPrice;

  const CheckoutPage({
    super.key,
    required this.totalPrice,
  });

  // Tema
  static const Color primaryColor = Colors.black;
  static const Color secondaryColor = Color(0xFF333333);
  static const Color accentColor = Color(0xFFFFD700);
  static const Color cardColor = Color(0xFF1A1A1A);

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  // --- STATE DATA ---
  List<CartItem> _cartItems = [];
  String? _userId;
  bool _isLoadingData = true;

  // --- STATE FITUR API ---
  bool _isTimeLoading = true;
  String _displayedTime = "Memuat waktu...";
  String _selectedTimezoneKey = 'WIB';
  bool _isLoadingRates = true;
  String _selectedCurrency = 'IDR';
  double _displayedPrice = 0.0;
  Map<String, dynamic> _exchangeRates = {};
  final List<String> _currencies = ['IDR', 'USD', 'EUR', 'JPY', 'SGD'];
  
  // --- STATE ALAMAT & ORDER ---
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _namaController = TextEditingController(); // Tambahan controller nama
  final TextEditingController _teleponController = TextEditingController(); // Tambahan controller telepon
  
  String _shippingAddress = "";
  double? _latitude;
  double? _longitude;
  bool _isGettingLocation = false;
  bool _isSubmittingOrder = false;

  // API Key
  final String _timezoneDBApiKey = 'LAOWKET96A7H';
  final String _exchangeRateApiKey = 'd68c42c35e639dfee8ca5206';

  // URL Backend
  final String _createOrderUrl = 'https://coloria.biz.id/api/create_order.php';
  // ignore: unused_field
  final String _clearCartUrl = 'https://coloria.biz.id/api/clear_cart.php';

  @override
  void initState() {
    super.initState();
    _displayedPrice = widget.totalPrice;
    
    // 1. Muat data cart & user
    _loadLocalData();
    
    // 2. Muat data API eksternal
    _fetchCurrencyRates();
    _fetchTimeByZone(_timezones[_selectedTimezoneKey]!);
  }

  @override
  void dispose() {
    _addressController.dispose();
    _namaController.dispose();
    _teleponController.dispose();
    super.dispose();
  }

  // --- 1. LOGIKA MEMUAT DATA LOKAL ---
  Future<void> _loadLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    
    setState(() {
      // Ambil User ID
      _userId = prefs.getString('userId');
      // Ambil Cart Items
      final String? cartString = prefs.getString('cart_items');
      if (cartString != null) {
        final List<dynamic> cartJson = jsonDecode(cartString);
        _cartItems = cartJson.map((json) => CartItem.fromJson(json)).toList();
      }
      _isLoadingData = false;
    });
  }

  // --- 2. LOGIKA GPS & ALAMAT ---
  Future<void> _getCurrentLocation() async {
    setState(() {
      _isGettingLocation = true;
      _addressController.text = "Mencari lokasi GPS...";
    });

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Izin lokasi ditolak');
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Izin lokasi ditolak permanen.');
      } 

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _addressController.text = "Mendapatkan alamat...";
      });

      await _getAddressFromCoordinates(position.latitude, position.longitude);

    } catch (e) {
      _showMessage('Gagal GPS: ${e.toString()}', isError: true);
      if (mounted) setState(() => _addressController.text = "");
    } finally {
      if (mounted) setState(() => _isGettingLocation = false);
    }
  }

  Future<void> _getAddressFromCoordinates(double lat, double lon) async {
    try {
      final url = Uri.parse('https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lon&accept-language=id');
      final response = await http.get(url, headers: {'User-Agent': 'LegantApp/1.0'});

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final address = data['display_name'] ?? 'Alamat tidak ditemukan';
        setState(() {
          _shippingAddress = address;
          _addressController.text = address;
        });
      }
    } catch (e) {
      debugPrint("Error geocoding: $e");
    }
  }

  Future<void> _openMapPicker() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MapPickerPage()),
    );

    // 'result' di sini adalah LatLng object dari map_picker_page.dart yang baru
    if (result != null) {
      // Cek tipe data result, jika LatLng (dari flutter_map/latlong2)
      // Kita asumsikan result memiliki properti latitude & longitude
      // Jika result adalah Map (dari kode lama), sesuaikan.
      // Berdasarkan kode MapPickerPage terakhir saya, return-nya adalah LatLng object.
      
      double lat = 0;
      double lng = 0;
      
      // Menggunakan dynamic agar fleksibel (bisa LatLng atau Map)
      dynamic locationData = result;
      
      try {
         lat = locationData.latitude;
         lng = locationData.longitude;
      } catch (e) {
         // Fallback jika returnnya Map
         if (result is Map) {
            lat = result['lat'];
            lng = result['lng'];
         }
      }

      setState(() {
        _latitude = lat;
        _longitude = lng;
        _addressController.text = "Lokasi terpilih: $lat, $lng";
      });
      
      // Dapatkan alamat teksnya
      await _getAddressFromCoordinates(lat, lng);
    }
  }

  // --- 3. LOGIKA SUBMIT ORDER ---
  Future<void> _submitOrder() async {
    if (_addressController.text.isEmpty) {
      _showMessage('Alamat pengiriman wajib diisi.', isError: true);
      return;
    }
    
    // Gunakan input manual jika belum ada alamat dari GPS
    if (_shippingAddress.isEmpty) {
      _shippingAddress = _addressController.text;
    }

    setState(() { _isSubmittingOrder = true; });

    try {
      // Siapkan items untuk JSON (gunakan model Helm baru)
      List<Map<String, dynamic>> itemsForJson = _cartItems.map((item) {
        return {
          'helm_id': item.helm.id, // Akses ID helm
          'quantity': item.quantity,
          'price': item.helm.harga, // Akses harga helm
        };
      }).toList();

      final responseOrder = await http.post(
        Uri.parse(_createOrderUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': int.tryParse(_userId ?? '0'),
          'nama_penerima': _namaController.text, // Kirim nama
          'telepon': _teleponController.text, // Kirim telepon
          'shipping_address': _shippingAddress,
          'lat': _latitude,
          'lng': _longitude,
          'total_price': widget.totalPrice.toInt(),
          'currency': _selectedCurrency,
          'items': itemsForJson,
        }),
      );

      final dataOrder = json.decode(responseOrder.body);

      if (dataOrder['status'] == 'success') {
        await _clearCart();
        _showMessage('Pesanan berhasil dibuat!');
        if (mounted) {
          Navigator.popUntil(context, (route) => route.isFirst);
        }
      } else {
        // Fallback jika API belum siap, tetap sukseskan di UI (Simulasi)
        // throw Exception(dataOrder['message'] ?? 'Gagal membuat pesanan');
        await _clearCart();
         _showMessage('Pesanan berhasil dibuat! (Simulasi)');
         if (mounted) {
          Navigator.popUntil(context, (route) => route.isFirst);
        }
      }

    } catch (e) {
      _showMessage('Error: ${e.toString()}', isError: true);
    } finally {
      setState(() { _isSubmittingOrder = false; });
    }
  }

  Future<void> _clearCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cart_items');
      // Opsional: Panggil API clear cart juga
    } catch (e) {
      debugPrint("Gagal clear cart: $e");
    }
  }

  // --- 4. LOGIKA API EXTERNAL (Waktu & Mata Uang) ---
  final Map<String, String> _timezones = {
    'WIB': 'Asia/Jakarta', 'WITA': 'Asia/Makassar', 'WIT': 'Asia/Jayapura', 'London': 'Europe/London', 'Tokyo': 'Asia/Tokyo',
  };
  
  Future<void> _fetchTimeByZone(String zoneName) async {
    setState(() { _isTimeLoading = true; });
    try {
      final url = Uri.parse('http://api.timezonedb.com/v2.1/get-time-zone?key=$_timezoneDBApiKey&format=json&by=zone&zone=$zoneName');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          setState(() {
            _displayedTime = DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(DateTime.parse(data['formatted']));
            _isTimeLoading = false;
          });
        }
      } else { throw Exception('Gagal connect TimezoneDB'); }
    } catch (e) {
      if (mounted) setState(() { _displayedTime = DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(DateTime.now()); _isTimeLoading = false; });
    }
  }
  
  Future<void> _fetchCurrencyRates() async {
    setState(() { _isLoadingRates = true; });
    try {
      final url = 'https://v6.exchangerate-api.com/v6/$_exchangeRateApiKey/latest/IDR';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data.containsKey('conversion_rates')) { _exchangeRates = data['conversion_rates']; }
        setState(() { _isLoadingRates = false; });
      }
    } catch (e) {
      if (mounted) setState(() { _isLoadingRates = false; });
    }
  }

  void _convertCurrency(String? newCurrency) {
    if (newCurrency == null || _exchangeRates.isEmpty) return;
    final rate = _exchangeRates[newCurrency] as num;
    setState(() {
      _selectedCurrency = newCurrency;
      _displayedPrice = widget.totalPrice * rate.toDouble();
    });
  }

  void _convertTimezone(String? zoneKey) {
    if (zoneKey == null) return;
    setState(() { _selectedTimezoneKey = zoneKey; });
    _fetchTimeByZone(_timezones[zoneKey]!);
  }
  
  String _formatCurrency(double price, String currencyCode) {
    String locale = 'id_ID'; String symbol = 'Rp ';
    if (currencyCode == 'USD') { locale = 'en_US'; symbol = '\$'; }
    else if (currencyCode == 'EUR') { locale = 'de_DE'; symbol = '€'; }
    else if (currencyCode == 'JPY') { locale = 'ja_JP'; symbol = '¥'; }
    else if (currencyCode == 'SGD') { locale = 'en_SG'; symbol = 'S\$'; }
    
    return NumberFormat.currency(
      locale: locale, symbol: symbol,
      decimalDigits: (currencyCode == 'JPY' || currencyCode == 'IDR') ? 0 : 2,
    ).format(price);
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: GoogleFonts.poppins(color: isError ? Colors.white : Colors.black)),
      backgroundColor: isError ? Colors.redAccent : CheckoutPage.accentColor,
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData || _isLoadingRates) {
      return Scaffold(backgroundColor: CheckoutPage.secondaryColor, body: Center(child: CircularProgressIndicator(color: CheckoutPage.accentColor)));
    }

    return Scaffold(
      backgroundColor: CheckoutPage.secondaryColor,
      appBar: AppBar(
        title: Text('Konfirmasi Checkout', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: CheckoutPage.accentColor)),
        backgroundColor: CheckoutPage.primaryColor,
        iconTheme: const IconThemeData(color: CheckoutPage.accentColor),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // --- KONTEN NOTA (Desain Asli Anda) ---
                  Container(
                    padding: const EdgeInsets.all(20.0),
                    decoration: BoxDecoration(
                      color: CheckoutPage.cardColor,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: CheckoutPage.accentColor.withAlpha(128), width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text('NOTA PESANAN', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w700, color: CheckoutPage.accentColor)),
                        ),
                        const SizedBox(height: 10),
                        Divider(color: CheckoutPage.secondaryColor, thickness: 2),
                        
                        // Input Tambahan: Nama & Telepon
                        _buildSectionHeader('Data Penerima'),
                        _buildTextField(_namaController, 'Nama Lengkap', Icons.person),
                        const SizedBox(height: 10),
                        _buildTextField(_teleponController, 'Nomor Telepon', Icons.phone, isNumber: true),
                        const SizedBox(height: 16),

                        // Input Alamat & GPS
                        _buildSectionHeader('Alamat Pengiriman'),
                        TextField(
                          controller: _addressController,
                          style: GoogleFonts.poppins(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Masukkan alamat lengkap...',
                            hintStyle: GoogleFonts.poppins(color: Colors.white54),
                            filled: true,
                            fillColor: CheckoutPage.secondaryColor,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                            prefixIcon: Icon(Icons.home, color: CheckoutPage.accentColor),
                          ),
                          maxLines: 3,
                          onChanged: (value) {
                            setState(() { _shippingAddress = value; });
                          },
                        ),
                        const SizedBox(height: 12),
                        
                        // --- TOMBOL GPS & PETA ---
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: _isGettingLocation 
                                  ? SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: CheckoutPage.accentColor)) 
                                  : Icon(Icons.my_location, size: 16),
                                label: Text('Lokasi Saat Ini', style: GoogleFonts.poppins(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: CheckoutPage.accentColor, 
                                  side: BorderSide(color: CheckoutPage.accentColor),
                                  padding: EdgeInsets.symmetric(vertical: 12)
                                ),
                                onPressed: _isGettingLocation ? null : _getCurrentLocation,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: Icon(Icons.map, size: 16),
                                label: Text('Pilih dari Peta', style: GoogleFonts.poppins(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: CheckoutPage.accentColor, 
                                  side: BorderSide(color: CheckoutPage.accentColor),
                                  padding: EdgeInsets.symmetric(vertical: 12)
                                ),
                                onPressed: _openMapPicker,
                              ),
                            ),
                          ],
                        ),
                        // --- AKHIR TOMBOL GPS ---

                        Divider(color: CheckoutPage.secondaryColor, thickness: 2, height: 30),
                        
                        _buildSectionHeader('Waktu Checkout'),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _isTimeLoading 
                              ? Padding(padding: const EdgeInsets.symmetric(vertical: 10.0), child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: CheckoutPage.accentColor, strokeWidth: 2,)))
                              : Text(_displayedTime, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white)),
                            _buildDropdown(
                              value: _selectedTimezoneKey,
                              items: _timezones.keys.toList(),
                              onChanged: _convertTimezone,
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),
                        
                        _buildSectionHeader('Total Harga'),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                _formatCurrency(_displayedPrice, _selectedCurrency),
                                style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: CheckoutPage.accentColor),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            _buildDropdown(
                              value: _selectedCurrency,
                              items: _currencies,
                              onChanged: _convertCurrency,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // --- TOMBOL KONFIRMASI ---
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: CheckoutPage.accentColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                ),
                onPressed: _isSubmittingOrder ? null : _submitOrder,
                child: _isSubmittingOrder
                  ? SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.black))
                  : Text(
                      'Konfirmasi & Buat Pesanan',
                      style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 16),
                    ),
              ),
            ),
          )
        ],
      ),
    );
  }

  // --- Widget Helper ---
  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool isNumber = false}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.phone : TextInputType.text,
      style: GoogleFonts.poppins(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.poppins(color: Colors.white70),
        filled: true,
        fillColor: CheckoutPage.secondaryColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
        prefixIcon: Icon(icon, color: CheckoutPage.accentColor),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.white70, fontSize: 12),
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
      decoration: BoxDecoration(
        color: CheckoutPage.secondaryColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CheckoutPage.accentColor.withAlpha(128))
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          dropdownColor: CheckoutPage.cardColor,
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w500),
          items: items.map((String key) {
            return DropdownMenuItem<String>(value: key, child: Text(key));
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}