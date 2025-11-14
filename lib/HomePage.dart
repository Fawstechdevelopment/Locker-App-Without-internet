// ignore_for_file: file_names, deprecated_member_use, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'LockerPage.dart';
import 'WalletPage.dart';
import 'PaymentHistoryPage.dart';
import 'LocationHistoryPage.dart';
import 'services/hive_locker_service.dart';
import 'services/encrypted_wifi_client.dart';
import 'dart:math' as math;
import 'package:locker/LoginPage.dart';
import 'services/user_session.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  static const double _perMinuteRate = 2.0; // currency units per minute
  static const double _minimumAmount = 10.0; // minimum charge
  /// Connect to ESP32 Wi-Fi
  // Future<bool> connectToEsp32() async {
  //   try {
  //     bool connected = await WiFiForIoTPlugin.connect(
  //       "Locker_AP1", // ESP32 SSID
  //       security: NetworkSecurity.WPA,
  //       joinOnce: true,
  //       withInternet: false, // ESP32 usually has no internet
  //     );
  //     debugPrint("ESP32 Wi-Fi connection: $connected");
  //     return connected;
  //   } catch (e) {
  //     debugPrint("Wi-Fi connection failed: $e");
  //     return false;
  //   }
  // }

  List<Map<String, dynamic>> _occupiedLockers = [];
  bool _loading = true;
  final double _walletBalance = 250.75; // Demo wallet balance

  @override
  void initState() {
    super.initState();
    _loadOccupiedLockers();
  }

  Future<void> _logout() async {
    print('HomePage: logout initiated');
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await UserSession.clear();
    print('HomePage: session cleared, navigating to Loginpage');
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const Loginpage()),
      (route) => false,
    );
  }

  Future<void> _loadOccupiedLockers() async {
    try {
      final data = await HiveLockerService.getOccupiedLockers();
      setState(() {
        _occupiedLockers = data;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _occupiedLockers = [];
        _loading = false;
      });
    }
  }

  void _openProfileMenu() {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return GestureDetector(
          onTap: () => Navigator.of(ctx).pop(),
          child: Container(
            color: Colors.black.withOpacity(0.35),
            child: GestureDetector(
              onTap: () {},
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  width: screenWidth * 0.78,
                  height: screenHeight,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header with logo and close
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: screenWidth * 0.04,
                            vertical: screenHeight * 0.02,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              SizedBox(
                                width: screenWidth * 0.22,
                                child:
                                    Image.asset('assets/images/BlueLogo.png'),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => Navigator.of(ctx).pop(),
                              ),
                            ],
                          ),
                        ),
                        // Profile block
                        InkWell(
                          child: Container(
                            width: double.infinity,
                            color: const Color(0xFF1565C0),
                            padding: EdgeInsets.symmetric(
                              horizontal: screenWidth * 0.04,
                              vertical: screenHeight * 0.02,
                            ),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  radius: 18,
                                  child: Icon(Icons.person),
                                ),
                                SizedBox(width: screenWidth * 0.03),
                                const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('User Name',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        )),
                                    SizedBox(height: 4),
                                    Text('+91XXXXXXXXXX',
                                        style: TextStyle(
                                          color: Colors.white70,
                                        )),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Menu items
                        _profileItem(
                          icon: Icons.wallet_giftcard_outlined,
                          label: 'Wallet',
                          onTap: _openWalletPage,
                        ),

                        _profileItem(
                          icon: Icons.history,
                          label: 'Payment History',
                          onTap: _openPaymentHistoryPage,
                        ),

                        _profileItem(
                            icon: Icons.location_history,
                            label: 'Location History',
                            onTap: _openLocationHistoryPage),

                        _profileItem(
                          icon: Icons.support_agent,
                          label: 'Support',
                          onTap: () {},
                        ),

                        _profileItem(
                          icon: Icons.info_outline,
                          label: 'About Us',
                          onTap: () {},
                        ),
                        const Spacer(),
                        // ElevatedButton(
                        //   style: ElevatedButton.styleFrom(
                        //     minimumSize: const Size(double.infinity, 48),
                        //   ),
                        //   onPressed: () {},
                        ElevatedButton.icon(
                          onPressed: _logout,
                          icon: const Icon(Icons.logout,
                              color: Color(0xFFB71C1C)),
                          label: const Text('logout',
                              style: TextStyle(color: Color(0xFFB71C1C))),
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: const Color(0xFFFFCDD2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                        //const Text('Version: 1.0.0',
                        //     style: TextStyle(color: Colors.black54)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _profileItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF1565C0)),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  void _openWalletPage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const WalletPage()),
    );
  }

  void _openPaymentHistoryPage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PaymentHistoryPage()),
    );
  }

  void _openLocationHistoryPage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const LocationHistoryPage()),
    );
  }

  Future<void> _startPaymentForLocker(Map<String, dynamic> locker) async {
    final int lockerNo = locker['number'] as int? ?? 0;
    // Calculate usage and amount due from occupancy duration if available
    final DateTime now = DateTime.now();
    final DateTime? occupiedAt = locker['occupiedAt'] as DateTime?;
    final Duration usage =
        occupiedAt != null ? now.difference(occupiedAt) : const Duration();
    final double amount = _calculateAmount(usage);

    // Prompt with wallet-only payment method showing duration and amount
    final bool proceed = await _confirmWalletPayment(amount, usage);
    if (!proceed) {
      return;
    }

    // 1) Require wallet payment first
    Map<String, dynamic>? paymentResult;
    try {
      // Show a simple loading dialog during payment
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const AlertDialog(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Text('Processing wallet payment...'),
            ],
          ),
        ),
      );
      // Simulate wallet payment processing and success
      await Future.delayed(const Duration(milliseconds: 800));
      paymentResult = {
        'status': 'success',
        'amount': amount,
        'txnRef': 'WALLET-${DateTime.now().millisecondsSinceEpoch}-$lockerNo',
      };
    } catch (e) {
      debugPrint('Wallet payment failed for L$lockerNo: $e');
    } finally {
      // Ensure loading dialog is closed
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    }

    if (paymentResult == null || paymentResult['status'] != 'success') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment failed. Please try again.')),
        );
      }
      // Optionally log failed payment
      final int minutes = (usage.inSeconds + 59) ~/ 60;
      final bool minimumApplied = (minutes * _perMinuteRate) < _minimumAmount;
      await HiveLockerService.logPayment(
        number: lockerNo,
        amount: amount,
        status: 'failed',
        txnRef: paymentResult?['txnRef'] ??
            'FAIL-${DateTime.now().millisecondsSinceEpoch}-$lockerNo',
        durationSeconds: usage.inSeconds,
        paidAt: DateTime.now(),
        minimumApplied: minimumApplied,
      );
      return;
    }

    // Log successful payment to Hive for history
    final int minutes = (usage.inSeconds + 59) ~/ 60;
    final bool minimumApplied = (minutes * _perMinuteRate) < _minimumAmount;
    await HiveLockerService.logPayment(
      number: lockerNo,
      amount: (paymentResult['amount'] as num?)?.toDouble() ?? amount,
      status: 'success',
      txnRef: paymentResult['txnRef'] as String? ??
          'TXN-${DateTime.now().millisecondsSinceEpoch}-$lockerNo',
      durationSeconds: usage.inSeconds,
      paidAt: DateTime.now(),
      minimumApplied: minimumApplied,
    );

    // 2) Open locker after successful payment (action 3, payment: 4)
    try {
      final payloadOpen = {
        "used_id": "sml001sar-1",
        "locker_addr": 1,
        "locker_no": lockerNo,
        "action": 3,
        "payment": 4,
      };
      await EncryptedWifiClient.sendEncryptedRequest(payloadOpen);
    } catch (e) {
      if (mounted) {
        debugPrint('Failed to send OPEN (3) for L$lockerNo: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to open locker.')),
        );
      }
      return;
    }

    // 3) Prompt user to close the door before finishing
    final bool confirmedClosed = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Door opened'),
            content: const Text(
                'Please close the door, then tap Confirm to finish.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Confirm'),
              ),
            ],
          ),
        ) ??
        true;

    if (!confirmedClosed) {
      return;
    }

    // 4) Close locker (action 4, payment: 4)
    try {
      final payloadClose = {
        "used_id": "sml001sar-1",
        "locker_addr": 1,
        "locker_no": lockerNo,
        "action": 4,
        "payment": 4,
      };
      await EncryptedWifiClient.sendEncryptedRequest(payloadClose);
    } catch (e) {
      if (mounted) {
        debugPrint('Failed to send CLOSE (4) for L$lockerNo: $e');
      }
    }

    // 5) Hardware unoccupy: send 0x08 (LOCKER EMPTY)
    try {
      final payload = {
        "used_id": "sml001sar-1",
        "locker_addr": 1,
        "locker_no": lockerNo,
        "action": 0x08,
      };
      await EncryptedWifiClient.sendEncryptedRequest(payload);
    } catch (e) {
      if (mounted) {
        // Suppress error SnackBar for request exceptions
        debugPrint('Failed to send EMPTY (0x08) for L$lockerNo: $e');
      }
    }

    // Update local Hive occupancy to empty and clear name
    await HiveLockerService.updateLocker(
      number: lockerNo,
      row: locker['row'] as int? ?? 0,
      col: locker['col'] as int? ?? 0,
      occupied: false,
      itemName: '',
      occupiedAt: null,
    );

    // Optionally, show a simple confirmation
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment successful. Locker opened.')),
      );
    }

    // Refresh list after returning
    await _loadOccupiedLockers();
  }

  double _calculateAmount(Duration usage) {
    final int minutes = (usage.inSeconds + 59) ~/ 60; // ceil to full minute
    final double amt = math.max(_minimumAmount, minutes * _perMinuteRate);
    return double.parse(amt.toStringAsFixed(2));
  }

  Future<bool> _confirmWalletPayment(double amount, Duration usage) async {
    final int minutes = _billableMinutes(usage);
    final double subtotal = minutes * _perMinuteRate;
    final bool minimumApplied = subtotal < _minimumAmount;
    final String contentText = minimumApplied
        ? 'Duration: ${_formatDuration(usage)}\nMinimum charge applied: ₹${_minimumAmount.toStringAsFixed(2)}\nTotal: ₹${amount.toStringAsFixed(2)}\nPayment method: Wallet'
        : 'Duration: ${_formatDuration(usage)}\nBillable minutes: $minutes\nRate: ₹${_perMinuteRate.toStringAsFixed(2)}/min\nSubtotal: ₹${subtotal.toStringAsFixed(2)}\nTotal: ₹${amount.toStringAsFixed(2)}\nPayment method: Wallet';
    final bool? ok = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        title: const Text('Wallet Payment'),
        content: Text(contentText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Pay with Wallet'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  String _formatDuration(Duration d) {
    final int h = d.inHours;
    final int m = d.inMinutes % 60;
    final int s = d.inSeconds % 60;
    if (h > 0) {
      return '${h}h ${m}m ${s}s';
    }
    if (m > 0) {
      return '${m}m ${s}s';
    }
    return '${s}s';
  }

  int _billableMinutes(Duration d) {
    final int seconds = d.inSeconds;
    if (seconds <= 0) return 0;
    return (seconds / 60).ceil();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top UI section
          Container(
            width: double.infinity,
            height: screenHeight * 0.35,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(0.50, 1.00),
                end: Alignment(0.50, -0.00),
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
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.04),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SizedBox(
                          width: screenWidth * 0.18,
                          height: screenHeight * 0.05,
                          child: Image.asset('assets/images/YellowLogo.png'),
                        ),
                        Row(
                          children: [
                            // Wallet icon with balance
                            GestureDetector(
                              onTap: _openWalletPage,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.account_balance_wallet,
                                      color: Color(0xFFE1F5FE),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '₹${_walletBalance.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: Color(0xFFE1F5FE),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Profile icon opens settings/profile menu
                            IconButton(
                              icon: const Icon(Icons.person_outline_rounded,
                                  color: Color(0xFFE1F5FE)),
                              onPressed: _openProfileMenu,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    left: screenWidth * 0.07,
                    top: screenHeight * 0.09,
                  ),
                  child: Text(
                    'Find drop-off locations',
                    style: TextStyle(
                      color: const Color(0xFFE1F5FE),
                      fontSize: screenWidth * 0.06,
                      fontFamily: 'Cirka',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(height: screenHeight * 0.02),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.07),
                  child: Container(
                    width: double.infinity,
                    height: screenHeight * 0.06,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE1F5FE),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x3F000000),
                          blurRadius: 15.7,
                          offset: Offset(0, 11),
                          spreadRadius: -7,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: "Search...",
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: screenWidth * 0.04,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          height: screenHeight * 0.06,
                          width: 1.5,
                          color: const Color(0xFF0D47A1),
                          margin: EdgeInsets.symmetric(
                              horizontal: screenWidth * 0.02),
                        ),
                        Padding(
                          padding: EdgeInsets.only(right: screenWidth * 0.03),
                          child: const Icon(Icons.search,
                              color: Colors.black54, size: 24),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.06),
            child: Text(
              'Occupied lockers',
              style: TextStyle(
                color: const Color(0xFF1565C0),
                fontSize: screenWidth * 0.06,
                fontFamily: 'Cirka',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.06),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : (_occupiedLockers.isEmpty
                      ? Center(
                          child: Text(
                            'No occupied lockers',
                            style: TextStyle(
                              color: const Color(0xFF1565C0),
                              fontSize: screenWidth * 0.045,
                              fontFamily: 'Gilroy-SemiBold',
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 20),
                          itemCount: _occupiedLockers.length,
                          itemBuilder: (context, index) {
                            final locker = _occupiedLockers[index];
                            final number = locker['number'] as int? ?? 0;
                            final name = locker['itemName'] as String? ?? '';
                            return Container(
                              margin:
                                  EdgeInsets.only(bottom: screenHeight * 0.02),
                              padding: EdgeInsets.symmetric(
                                  horizontal: screenWidth * 0.04),
                              height: screenHeight * 0.08,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1565C0),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: ListTile(
                                onTap: () => _startPaymentForLocker(locker),
                                title: Text(
                                  'Locker $number',
                                  style: TextStyle(
                                    color: const Color(0xFFFBFBFB),
                                    fontSize: screenWidth * 0.04,
                                    fontFamily: 'Gilroy-SemiBold',
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                subtitle: Text(
                                  name.isNotEmpty ? name : 'Unnamed item',
                                  style: TextStyle(
                                    color: const Color(0xFFFFF9C4),
                                    fontSize: screenWidth * 0.03,
                                    fontFamily: 'Gilroy-SemiBold',
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                trailing: const Icon(Icons.arrow_forward,
                                    color: Colors.white),
                              ),
                            );
                          },
                        )),
            ),
          ),
        ],
      ),

      // Bottom navigation button
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: screenWidth * 0.06,
            vertical: screenHeight * 0.02,
          ),
          child: SizedBox(
            width: double.infinity,
            height: screenHeight * 0.06,
            child: ElevatedButton(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const Lockerpage(),
                  ),
                );
                // Reload list when returning from Locker page
                _loadOccupiedLockers();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: Text(
                'Access Lockers',
                style: TextStyle(
                  color: const Color(0xFFE1F5FE),
                  fontSize: screenWidth * 0.045,
                  fontFamily: 'Gilroy-SemiBold',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
