// ignore_for_file: file_names

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:locker/services/network_scope.dart';

class Otppage extends StatefulWidget {
  const Otppage({super.key});

  @override
  State<Otppage> createState() => _OtppageState();
}

class _OtppageState extends State<Otppage> {
  final TextEditingController _otpController = TextEditingController();
  bool isOtpValid = false;

  @override
  void initState() {
    super.initState();
    _otpController.addListener(_validateOtp);
  }

  void _validateOtp() {
    final otp = _otpController.text.trim();
    final valid = otp.length == 6; // ✅ 6-digit OTP
    if (valid != isOtpValid) {
      setState(() => isOtpValid = valid);
    }
  }

  @override
  void dispose() {
    _otpController.removeListener(_validateOtp);
    _otpController.dispose();
    super.dispose();
  }

  // void _onVerify() {
  //   if (!isOtpValid) return;
  //   debugPrint('OTP entered: ${_otpController.text}');
  //   Navigator.of(context).push(MaterialPageRoute(builder: (_)=>SignupInfo()));
  // }

  void _onResendOtp() {
    debugPrint('Resend OTP tapped');
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;

    return NetworkAccessScope(
      externalAllowed: true,
      child: Scaffold(
      resizeToAvoidBottomInset: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final maxH = constraints.maxHeight;
          return SingleChildScrollView(

            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: maxH),
              child: IntrinsicHeight(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // ---------------- TOP SECTION ----------------
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          height: h * 0.35,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment(0.50, 1.00),
                              end: Alignment(0.50, -0.00),
                              colors: [
                                Color(0xFFFFF59D),
                                Color(0xFFFFEE58),
                                Color(0xFFFDD835),
                              ],
                            ),
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: w * 0.08),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: h * 0.05),
                                Center(
                                  child: SizedBox(
                                    width: w * 0.18,
                                    height: h * 0.05,
                                    child: Image.asset('assets/images/BlueLogo.png'),
                                  ),
                                ),
                                SizedBox(height: h * 0.16),
                                Text(
                                  'OTP Verification',
                                  style: TextStyle(
                                    color: const Color(0xFF161616),
                                    fontSize: w * 0.06, // Responsive font
                                    fontFamily: 'Cirka',
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: h * 0.001),
                                SizedBox(
                                  width: w * 0.65,
                                  child: Text(
                                    'WE HAVE SENT A ONE TIME PASSWORD TO YOUR DEVICE',
                                    style: TextStyle(
                                      color: const Color(0xFF8A8A8A),
                                      fontSize: w * 0.028, // Responsive font
                                      fontFamily: 'Gilroy-SemiBold',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        SizedBox(height: h * 0.04),

                        // ---------------- OTP FIELD ----------------
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: w * 0.08),
                          child: SizedBox(
                            width: double.infinity,
                            child: TextField(
                              controller: _otpController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.start,
                              style: TextStyle(
                                fontSize: w * 0.045, // Responsive font
                                letterSpacing: 2,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                              ],
                              decoration: InputDecoration(
                                labelText: 'OTP',
                                labelStyle: TextStyle(fontSize: w * 0.04),
                                counterText: '',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // ---------------- RESEND OTP ----------------
                        Padding(
                          padding: EdgeInsets.only(left: w * 0.08, top: h * 0.02),
                          child: GestureDetector(
                            onTap: _onResendOtp,
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Didn’t receive the OTP? ',
                                    style: TextStyle(
                                      color: const Color(0xFF8A8A8A),
                                      fontSize: w * 0.035,
                                      fontFamily: 'Gilroy-Regular',
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'Resend OTP',
                                    style: TextStyle(
                                      color: const Color(0xFF121212),
                                      fontSize: w * 0.035,
                                      fontFamily: 'Gilroy-Regular',
                                      fontWeight: FontWeight.w500,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // ---------------- BUTTON LEFT ----------------
                    Padding(
                      padding: EdgeInsets.only(left: w * 0.08, top: h * 0.03, bottom: h * 0.05),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          // onTap: isOtpValid ? _onVerify : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: w * 0.55,
                            height: h * 0.06,
                            decoration: BoxDecoration(
                              color: isOtpValid
                                  ? const Color(0xFF1565C0)
                                  : const Color(0xFF64B5F6),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Verify →',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: w * 0.045, // Responsive font
                                fontFamily: 'Gilroy-Bold',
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
          );
        },
      ),
      ),
    );
  }
}
