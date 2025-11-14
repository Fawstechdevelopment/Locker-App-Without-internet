// ignore_for_file: file_names, use_build_context_synchronously

import 'dart:math';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:locker/HomePage.dart';
import 'Loading_Page.dart'; // Make sure this exists
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:locker/services/network_scope.dart';
import 'services/user_session.dart';

class SignupInfo extends StatefulWidget {
  final String phonenumber;
  const SignupInfo({super.key, required this.phonenumber});

  @override
  State<SignupInfo> createState() => _SignupInfoState();
}

class _SignupInfoState extends State<SignupInfo> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  String? selectedState;
  String? selectedCountry;

  final List<String> states = [
    'Kerala',
    'Tamil Nadu',
    'Karnataka',
    'Maharashtra',
    'Delhi'
  ];
  final List<String> countries = ['India', 'USA', 'UK', 'Canada', 'Australia'];

  String generateRandomId(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rand = Random();
    return List.generate(length, (index) => chars[rand.nextInt(chars.length)])
        .join();
  }

  Future<bool> hasInternet() async {
    final result = await Connectivity().checkConnectivity();
    // ignore: unrelated_type_equality_checks
    if (result == ConnectivityResult.none) return false;
    try {
      final lookup = await InternetAddress.lookup('firestore.googleapis.com');
      return lookup.isNotEmpty && lookup.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _onContinue() async {
    if (!_formKey.currentState!.validate()) return;

    // Show LoadingPage
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoadingPage()),
    );

    try {
      if (!await hasInternet()) {
        Navigator.pop(context);
        Fluttertoast.showToast(
            msg:
                "No internet connection. Please connect to Wi‑Fi or mobile data.");
        return;
      }

      final phone = widget.phonenumber;
      final email = _emailController.text.trim();

      // Check phone
      final phoneQuery = await FirebaseFirestore.instance
          .collection('Users')
          .where('phone', isEqualTo: phone)
          .limit(1)
          .get();

      if (phoneQuery.docs.isNotEmpty) {
        Navigator.pop(context); // Remove LoadingPage
        Fluttertoast.showToast(msg: "Welcome back! Signing you in.");
        final doc = phoneQuery.docs.first;
        final data = doc.data();
        await UserSession.setLoggedIn(
          uid: doc.id,
          name: data['name'],
          email: data['email'],
          phone: data['phone'],
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const Homepage()),
        );
        return;
      }

      // Check email
      final emailQuery = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (emailQuery.docs.isNotEmpty) {
        Navigator.pop(context); // Remove LoadingPage
        Fluttertoast.showToast(msg: "Welcome back! Signing you in.");
        final doc = emailQuery.docs.first;
        final data = doc.data();
        await UserSession.setLoggedIn(
          uid: doc.id,
          name: data['name'],
          email: data['email'],
          phone: data['phone'],
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const Homepage()),
        );
        return;
      }

      // Create user
      final username = _nameController.text.trim();
      final randomId = generateRandomId(4);
      final docId = "${username}_$randomId";

      final data = {
        'uid': docId,
        'name': username,
        'phone': phone,
        'email': email,
        'city': _cityController.text.trim(),
        'state': selectedState,
        'country': selectedCountry,
      };

      await FirebaseFirestore.instance.collection('Users').doc(docId).set(data);
      Navigator.pop(context); // Remove LoadingPage
      Fluttertoast.showToast(msg: "Account created successfully!");
      await UserSession.setLoggedIn(
        uid: docId,
        name: username,
        email: email,
        phone: phone,
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const Homepage()),
      );
    } catch (e) {
      Navigator.pop(context); // Remove LoadingPage
      Fluttertoast.showToast(msg: "Error creating user: $e");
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
                // Top section
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      height: screenHeight * 0.35,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(0.5, 1),
                          end: Alignment(0.5, 0),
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
                                top: screenHeight * 0.18),
                            child: const Text(
                              'LOGIN/SIGNUP',
                              style: TextStyle(
                                  color: Color(0xFFD2D2D2), fontSize: 14),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.08),
                            child: const Text(
                              'Personal Info',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: screenHeight * 0.03),

                    // Form Fields
                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          _buildTextField(
                              screenWidth, 'Full Name', _nameController,
                              validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return "Enter your name";
                            }
                            return null;
                          }),
                          SizedBox(height: screenHeight * 0.02),
                          _buildTextField(
                              screenWidth, 'Email', _emailController,
                              validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return "Enter your email";
                            }
                            bool emailValid = RegExp(
                                    r"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,4}$")
                                .hasMatch(val.trim());
                            if (!emailValid) return "Enter valid email";
                            return null;
                          }),
                          SizedBox(height: screenHeight * 0.02),
                          _buildTextField(screenWidth, 'City', _cityController,
                              validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return "Enter your city";
                            }
                            return null;
                          }),
                          SizedBox(height: screenHeight * 0.02),
                          _buildDropdown(
                              screenWidth, 'State', states, selectedState,
                              (value) {
                            setState(() {
                              selectedState = value;
                            });
                          }, validator: (val) {
                            if (val == null || val.isEmpty) {
                              return "Select state";
                            }
                            return null;
                          }),
                          SizedBox(height: screenHeight * 0.02),
                          _buildDropdown(screenWidth, 'Country', countries,
                              selectedCountry, (value) {
                            setState(() {
                              selectedCountry = value;
                            });
                          }, validator: (val) {
                            if (val == null || val.isEmpty) {
                              return "Select country";
                            }
                            return null;
                          }),
                        ],
                      ),
                    ),
                  ],
                ),

                // Bottom/button
                Padding(
                  padding: EdgeInsets.only(
                      left: screenWidth * 0.08, bottom: screenHeight * 0.05),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: _onContinue,
                      child: Container(
                        width: screenWidth * 0.5,
                        height: screenHeight * 0.06,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1565C0),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Center(
                          child: Text(
                            'Agree & Continue →',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
      double width, String label, TextEditingController controller,
      {String? Function(String?)? validator}) {
    return Center(
      child: SizedBox(
        width: width * 0.85,
        child: TextFormField(
          controller: controller,
          validator: validator,
          decoration: InputDecoration(
            labelText: label,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(double width, String hint, List<String> items,
      String? selectedValue, Function(String?) onChanged,
      {String? Function(String?)? validator}) {
    return Center(
      child: SizedBox(
        width: width * 0.85,
        child: DropdownButtonFormField<String>(
          initialValue: selectedValue,
          hint: Text(hint),
          validator: validator,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
          ),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
