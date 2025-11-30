// lib/feedback_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/api_service.dart'; // Impor ini sekarang akan BERHASIL
import 'models/feedback_message.dart'; // Impor ini sekarang akan BERHASIL

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final TextEditingController _textController = TextEditingController();
  final ApiService _apiService = ApiService();
  
  late Future<List<FeedbackMessage>> _messagesFuture;
  String _currentUserId = "";
  bool _isSending = false;

  // Tema warna dari login.dart
  final Color primaryColor = Colors.black;
  final Color secondaryColor = const Color(0xFF333333);
  final Color accentColor = const Color(0xFFFFD700);
  final Color cardColor = const Color(0xFF1A1A1A);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUserId = prefs.getString('userId') ?? ""; 
    
    setState(() {
      _messagesFuture = _apiService.getFeedback();
    });
  }

  void _sendMessage() async {
    final text = _textController.text;
    if (text.trim().isEmpty) return;

    setState(() {
      _isSending = true;
    });

    try {
        await _apiService.postFeedback(text);
      _textController.clear();
        if (mounted) {
          FocusScope.of(context).unfocus();
        }
      _loadData(); // Refresh pesan setelah berhasil kirim
    } catch (e) {
      // Perbaikan: Menambahkan cek 'mounted'
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim: ${e.toString()}', style: GoogleFonts.poppins()),
          backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: secondaryColor,
      appBar: AppBar(
        title: Text('Kesan dan Pesan', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        backgroundColor: primaryColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<FeedbackMessage>>(
              future: _messagesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator(color: accentColor));
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}', style: GoogleFonts.poppins(color: Colors.redAccent)));
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(child: Text('Belum ada pesan.', style: GoogleFonts.poppins()));
                }

                final messages = snapshot.data!;
                return ListView.builder(
                  padding: const EdgeInsets.all(8.0),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final bool isMe = message.idUser == _currentUserId;
                    return _buildMessageBubble(message, isMe);
                  },
                );
              },
            ),
          ),
          _buildTextInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(FeedbackMessage message, bool isMe) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMe)
            CircleAvatar(
              backgroundImage: NetworkImage(message.fullFotoUrl),
              radius: 20,
              onBackgroundImageError: (exception, stackTrace) {},
            ),
          if (!isMe) const SizedBox(width: 8),
          
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              decoration: BoxDecoration(
                // --- PERBAIKAN: 'withOpacity' yang deprecated ---
                color: isMe ? accentColor.withAlpha(204) : cardColor, // 204 adalah 80% opacity
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(0),
                  bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(16),
                ),
              ),
              child: Column(
                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isMe)
                    Text(
                      message.namaUser,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  if (!isMe) const SizedBox(height: 4),
                  
                  Text(
                    message.text,
                    style: GoogleFonts.poppins(
                      color: isMe ? Colors.black : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextInputArea() {
    return Container(
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        color: primaryColor,
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _textController,
              style: GoogleFonts.poppins(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Tulis kesan Anda...',
                hintStyle: GoogleFonts.poppins(color: Colors.grey[400]),
                filled: true,
                fillColor: cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)
              ),
              minLines: 1,
              maxLines: 5,
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 24,
            backgroundColor: accentColor,
            child: _isSending
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                : IconButton(
                    icon: const Icon(Icons.send, color: Colors.black),
                    onPressed: _sendMessage,
                  ),
          ),
        ],
      ),
    );
  }
}