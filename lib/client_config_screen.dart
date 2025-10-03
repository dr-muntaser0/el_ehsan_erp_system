import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/login_screen.dart';
import 'dart:ui' as ui;

class ClientConfigScreen extends StatefulWidget {
  const ClientConfigScreen({super.key});

  @override
  State<ClientConfigScreen> createState() => _ClientConfigScreenState();
}

class _ClientConfigScreenState extends State<ClientConfigScreen> {
  final TextEditingController _codeController = TextEditingController();

  Future<void> _saveCodeAndContinue() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('client_code', _codeController.text.trim());

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("أدخل كود العميل")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _codeController,
              decoration: const InputDecoration(
                labelText: "الكود",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saveCodeAndContinue,
              child: const Text("متابعة"),
            ),
          ],
        ),
      ),
    );
  }
}


