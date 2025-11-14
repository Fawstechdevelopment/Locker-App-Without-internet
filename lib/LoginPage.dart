// ignore_for_file: file_names, unrelated_type_equality_checks, use_build_context_synchronously

import 'dart:async';
import 'dart:math';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:locker/HomePage.dart';
import 'package:locker/SiginUp_Info.dart';
import 'Loading_Page.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:locker/services/network_scope.dart';
import 'services/user_session.dart';

class Loginpage extends StatefulWidget {
  const Loginpage({super.key});

  @override
  State<Loginpage> createState() => _LoginpageState();
}

class _LoginpageState extends State<Loginpage> {
  final TextEditingController _phoneController = TextEditingController();
  bool isValidNumber = false;
  bool phoneExists = false;
  Timer? _debounce;

  final GoogleSignIn googleSignIn = GoogleSignIn();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_onPhoneChanged);
  }

  Future<bool> hasInternet() async {
    final result = await Connectivity().checkConnectivity();
    if (result == ConnectivityResult.none) return false;
    try {
      final lookup = await InternetAddress.lookup('firestore.googleapis.com');
      return lookup.isNotEmpty && lookup.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void _onPhoneChanged() {
    final phone = _phoneController.text.trim();

    setState(() {
      isValidNumber = phone.length == 10 && RegExp(r'^[0-9]+$').hasMatch(phone);
      phoneExists = false;
    });

    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      if (isValidNumber) {
        if (!await hasInternet()) {
          Fluttertoast.showToast(
              msg: "No internet connection. Please connect to the internet.");
          return;
        }
        try {
          final snapshot = await FirebaseFirestore.instance
              .collection('Users')
              .where('phone', isEqualTo: '+91$phone')
              .limit(1)
              .get();

          if (snapshot.docs.isNotEmpty) {
            phoneExists = true;
            Fluttertoast.showToast(msg: "Phone number already exists!");
          } else {
            phoneExists = false;
          }

          if (mounted) setState(() {});
        } catch (e) {
          if (kDebugMode) print('Phone check error: $e');
        }
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _phoneController.dispose();
    super.dispose();
  }

  String generateRandomId(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    Random rand = Random();
    return List.generate(length, (index) => chars[rand.nextInt(chars.length)])
        .join();
  }

  Future<void> checkAndNavigate() async {
    final phone = _phoneController.text.trim();

    if (!isValidNumber) {
      Fluttertoast.showToast(
          msg: "Please enter a valid 10 digit mobile number");
      return;
    }

    if (phoneExists) {
      Fluttertoast.showToast(msg: "Phone number already exists! Please login.");
      return;
    }

    // Show LoadingPage
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoadingPage()),
    );

    try {
      final userQuery = await FirebaseFirestore.instance
          .collection('Users')
          .where('phone', isEqualTo: phone)
          .limit(1)
          .get();

      Navigator.pop(context); // Remove LoadingPage

      if (userQuery.docs.isEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SignupInfo(phonenumber: phone),
          ),
        );
      } else {
        // Persist session for existing user
        final doc = userQuery.docs.first;
        final data = doc.data();
        await UserSession.setLoggedIn(
          uid: doc.id,
          name: data['name'],
          email: data['email'],
          phone: data['phone'],
        );
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const Homepage()),
        );
      }
    } catch (e) {
      Navigator.pop(context);
      Fluttertoast.showToast(msg: "Something went wrong: $e");
    }
  }

  Future<void> signInwithGoogle() async {
    if (!await hasInternet()) {
      Fluttertoast.showToast(
          msg:
              "No internet connection. Please connect to Wi‑Fi or mobile data.");
      return;
    }
    // Show LoadingPage
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoadingPage()),
    );

    try {
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        Navigator.pop(context);
        Fluttertoast.showToast(msg: "Google Sign-In cancelled");
        return;
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential result = await _auth.signInWithCredential(credential);
      User? user = result.user;

      if (user != null) {
        final emailQuery = await FirebaseFirestore.instance
            .collection('Users')
            .where('email', isEqualTo: user.email)
            .limit(1)
            .get();

        if (emailQuery.docs.isNotEmpty) {
          Fluttertoast.showToast(msg: "Welcome back ${user.displayName}");
        } else {
          final phoneQuery = await FirebaseFirestore.instance
              .collection('Users')
              .where('phone', isEqualTo: user.phoneNumber)
              .limit(1)
              .get();

          if (phoneQuery.docs.isNotEmpty) {
            Fluttertoast.showToast(msg: "Welcome back ${user.displayName}");
          } else {
            String baseName = user.displayName ?? "User";
            baseName = baseName.split(" ").first;
            String randomId = generateRandomId(3);
            String customId = "${baseName}_$randomId";

            await FirebaseFirestore.instance
                .collection('Users')
                .doc(customId)
                .set({
              'uid': customId,
              'name': user.displayName,
              'email': user.email,
              'phone': user.phoneNumber,
              'country': '',
              'city': '',
              'state': '',
            });
            Fluttertoast.showToast(
                msg: "Account created for ${user.displayName}");
          }
        }

        // Persist session using Firebase user info
        await UserSession.setLoggedIn(
          uid: user.uid,
          name: user.displayName,
          email: user.email,
          phone: user.phoneNumber,
        );

        Navigator.pop(context); // Remove LoadingPage
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const Homepage()),
        );
      }
    } catch (e) {
      Navigator.pop(context);
      Fluttertoast.showToast(msg: "Google Sign-In Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return NetworkAccessScope(
      externalAllowed: true,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SingleChildScrollView(
          child: SizedBox(
            height: screenHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      height: screenHeight * 0.35,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(0.5, 1.0),
                          end: Alignment(0.5, -0.0),
                          colors: [
                            Color(0xFF1E88E5),
                            Color(0xFF1565C0),
                            Color(0xFF0D47A1),
                          ],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: screenHeight * 0.05),
                          Center(
                            child: SizedBox(
                              width: screenWidth * 0.18,
                              height: screenHeight * 0.05,
                              child:
                                  Image.asset('assets/images/YellowLogo.png'),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.only(
                              left: screenWidth * 0.08,
                              top: screenHeight * 0.18,
                            ),
                            child: Text(
                              'LOGIN/SIGNUP',
                              style: TextStyle(
                                color: const Color(0xFFD2D2D2),
                                fontSize: screenWidth * 0.03,
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.08),
                            child: Text(
                              "Welcome, let's begin!",
                              style: TextStyle(
                                color: const Color(0xFFFBFBFB),
                                fontSize: screenWidth * 0.06,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: screenHeight * 0.03),

                    Center(
                      child: SizedBox(
                        width: screenWidth * 0.85,
                        child: TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: InputDecoration(
                            prefixText: '+91 ',
                            labelText: 'Mobile Number',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),

                    if (phoneExists)
                      const Padding(
                        padding: EdgeInsets.only(top: 8.0),
                        child: Text(
                          "Phone number already exists!",
                          style: TextStyle(color: Colors.red),
                        ),
                      ),

                    SizedBox(height: screenHeight * 0.02),
                    const Center(
                      child: Text(
                        'OR',
                        style: TextStyle(color: Color(0xFF161616)),
                      ),
                    ),
                    SizedBox(height: screenHeight * 0.01),

                    // Google SignIn Button
                    GestureDetector(
                      onTap: signInwithGoogle,
                      child: Center(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: screenWidth * 0.04,
                            vertical: screenHeight * 0.008,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.grey,
                              width: 0.8,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.white,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: screenWidth * 0.05,
                                height: screenWidth * 0.05,
                                child: Image.asset('assets/images/google.png'),
                              ),
                              SizedBox(width: screenWidth * 0.02),
                              Text(
                                'Sign in with Google',
                                style: TextStyle(
                                  fontSize: screenWidth * 0.035,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'By using this service you accept the ',
                              style: TextStyle(color: Color(0xFF8A8A8A)),
                            ),
                            TextSpan(
                              text: 'terms',
                              style: TextStyle(
                                color: Colors.black,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            TextSpan(text: ' and '),
                            TextSpan(
                              text: 'conditions',
                              style: TextStyle(
                                color: Colors.black,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.02),
                      GestureDetector(
                        onTap: checkAndNavigate,
                        child: Container(
                          width: screenWidth * 0.5,
                          height: screenHeight * 0.06,
                          decoration: const BoxDecoration(
                            color: Color(0xFF1565C0),
                          ),
                          child: const Center(
                            child: Text(
                              'Agree & Continue →',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.05),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
