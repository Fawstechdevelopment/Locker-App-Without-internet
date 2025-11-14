// ignore_for_file: file_names, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'dart:async';

import 'package:locker/LoginPage.dart';
import 'package:locker/HomePage.dart';
import 'services/user_session.dart';

class Splashpage extends StatefulWidget {
  final Widget? next;
  final Duration delay;
  const Splashpage(
      {super.key, this.next, this.delay = const Duration(seconds: 3)});

  @override
  State<Splashpage> createState() => _SplashpageState();
}

class _SplashpageState extends State<Splashpage> {
  @override
  void initState() {
    super.initState();

    // Navigate after delay
    Future.delayed(widget.delay, () async {
      final loggedIn = await UserSession.isLoggedIn();
      print('SplashPage: isLoggedIn = $loggedIn');
      final target = widget.next ?? (loggedIn ? const Homepage() : const Loginpage());
      print('SplashPage: routing to ${loggedIn ? 'Homepage' : 'Loginpage'}');
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => target));
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(0.50, 1.00),
            end: Alignment(0.50, -0.00),
            colors: [Color(0xFF1E88E5), Color(0xFF1565C0), Color(0xFF0D47A1)],
          ),
        ),
        child: Center(
          child: SizedBox(
            width: w * 0.25, // ✅ Responsive size
            height: w * 0.25,
            child: Image.asset('assets/images/Logo.png'),
          ),
        ),
      ),
    );
  }
}
