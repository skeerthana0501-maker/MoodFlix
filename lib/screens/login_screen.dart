import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  Future<void> _signIn() async {
    try {
      await FirebaseAuth.instance.signInAnonymously();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: const EdgeInsets.all(40),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A1A1A), Colors.black],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('MOODFLIX', 
              textAlign: TextAlign.center,
              style: GoogleFonts.anton(
                fontSize: 48, 
                color: const Color(0xFFFF6321), 
                letterSpacing: 4
              )
            ),
            const SizedBox(height: 12),
            Text('YOUR EMOTIONAL ARCHIVE.', 
              textAlign: TextAlign.center,
              style: GoogleFonts.jetbrainsMono(
                fontSize: 10, 
                color: Colors.white24, 
                letterSpacing: 2
              )
            ),
            const SizedBox(height: 60),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'IDENTIFIER', labelStyle: TextStyle(fontSize: 10)),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'KEYCODE', labelStyle: TextStyle(fontSize: 10)),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: _signIn,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF6321),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              ),
              child: const Text('INITIALIZE SESSION', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => FirebaseAuth.instance.signInAnonymously(),
              child: const Text('BYPASS LOGIN (VISITOR)', style: TextStyle(color: Colors.white38, fontSize: 10)),
            )
          ],
        ),
      ),
    );
  }
}
