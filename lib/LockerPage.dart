// ignore_for_file: file_names, use_build_context_synchronously, deprecated_member_use

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';
import 'package:locker/services/encrypted_wifi_client.dart';
import 'package:locker/services/hive_locker_service.dart';
import 'package:locker/services/network_scope.dart';

class _PaymentResult {
  final int methodCode;
  final String txnRef;
  final double amount;
  _PaymentResult(
      {required this.methodCode, required this.txnRef, required this.amount});
}

class Lockerpage extends StatefulWidget {
  const Lockerpage({super.key});

  @override
  State<Lockerpage> createState() => _LockerpageState();
}

class _LockerpageState extends State<Lockerpage>
    with SingleTickerProviderStateMixin {
  final int rowCount = 4;
  final int columnCount = 5;
  late List<List<bool>> lockerState;
  final TextEditingController _itemNameCtrl = TextEditingController();

  // Design reference cell size
  static const double _designLockerW = 55.67;
  static const double _designLockerH = 50.66;

  // Pricing
  static const double _perMinuteRate = 2.0; // currency units per minute
  static const double _minimumAmount = 10.0; // minimum charge

  // Unlock logic
  int? _selectedIndex;
  int? _unlockedIndex;
  bool _isUnlocked = false;
  Timer? _countdownTimer;
  Duration _remaining = const Duration(seconds: 15);
  final Duration _unlockDuration = const Duration(seconds: 15);
  bool _doorIsClosed = true;
  DateTime? _unlockStartedAt;
  bool _paymentRequired = false;

  late AnimationController _barController;

  @override
  void initState() {
    super.initState();
    lockerState = List.generate(
      rowCount,
      (_) =>
          List.generate(columnCount, (_) => false), // default until Hive loads
    );
    _barController = AnimationController(
      vsync: this,
      duration: _unlockDuration,
    );
    _initLocalState();
  }

  Future<void> _initLocalState() async {
    final state = await HiveLockerService.loadLockerState(
        rows: rowCount, cols: columnCount);
    if (!mounted) return;
    setState(() {
      lockerState = state;
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _barController.dispose();
    _itemNameCtrl.dispose();
    super.dispose();
  }

  // Helper function to convert internal index to column-wise locker number
  int _getLockerNumber(int index) {
    final int row = index ~/ columnCount;
    final int col = index % columnCount;
    // Column-wise numbering: top-to-bottom down each column
    return col * rowCount + row + 1;
  }

  double _calculateAmount(Duration usage) {
    final int minutes = (usage.inSeconds + 59) ~/ 60; // ceil to full minute
    final double amt = math.max(_minimumAmount, minutes * _perMinuteRate);
    return double.parse(amt.toStringAsFixed(2));
  }

  Future<void> _askOccupancyAndSet(int index) async {
    // Show popup: user decides occupancy, we send corresponding request
    final bool? hasObject = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Vault Occupancy'),
          content: const Text('Is there any object in the vault?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );
    if (hasObject == null) return;

    // If user selected 'No', vibrate the phone and ask for confirmation
    if (hasObject == false) {
      try {
        final bool canVibrate =
            await (Vibration.hasVibrator());
        if (canVibrate) {
          // Strong pulse pattern totaling ~2 seconds for better feel
          // Pattern: start immediately, 700ms vibrate, 200ms pause, repeat x3
          final List<int> pattern = [0, 700, 200, 700, 200, 700];
          final bool hasCustom =
              await (Vibration.hasCustomVibrationsSupport());
          final bool hasAmp =
              await (Vibration.hasAmplitudeControl());
          if (hasCustom) {
            if (hasAmp) {
              // Maximum intensity pulses where supported (Android API 26+)
              await Vibration.vibrate(
                pattern: pattern,
                intensities: const [255, 255, 255, 255, 255],
              );
            } else {
              await Vibration.vibrate(pattern: pattern);
            }
          } else {
            // Device supports vibration but not custom patterns; use 2s continuous
            await Vibration.vibrate(duration: 2000);
          }
        } else {
          // Fallback: simulate strong alert with repeated heavy impacts for ~2 seconds
          final DateTime end = DateTime.now().add(const Duration(seconds: 2));
          while (DateTime.now().isBefore(end)) {
            await HapticFeedback.heavyImpact();
            await Future.delayed(const Duration(milliseconds: 250));
          }
        }
      } catch (_) {
        // Final fallback
        await HapticFeedback.vibrate();
      }

      final bool? confirmEmpty = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            title: const Text('Confirm Empty'),
            content: const Text(
                'You selected No. Please confirm the vault is empty.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Confirm'),
              ),
            ],
          );
        },
      );

      if (confirmEmpty != true) {
        // User cancelled confirmation; abort without changing occupancy
        return;
      }
    }

    final int lockerNo = _getLockerNumber(index);
    final int actionCode = hasObject ? 0x07 : 0x08; // 0x07 OCCUPIED, 0x08 EMPTY

    // Send request to hardware reflecting user's choice
    final payload = {
      "used_id": "sml001sar-1",
      "locker_addr": 1,
      "locker_no": lockerNo,
      "action": actionCode,
    };
    try {
      final res = await EncryptedWifiClient.sendEncryptedRequest(payload);
      if (!mounted) return;
      // Suppress auto SnackBar; keep UI clean. Use debugPrint instead.
      debugPrint('Sent ${hasObject ? 'OCCUPIED (0x07)' : 'EMPTY (0x08)'} for locker $lockerNo: ${res.toString()}');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status request failed for $lockerNo: $e')),
      );
      // Continue to set local state based on user input
    }

    final int row = index ~/ columnCount;
    final int col = index % columnCount;
    setState(() {
      lockerState[row][col] = hasObject;
    });

    await HiveLockerService.updateLocker(
      number: lockerNo,
      row: row,
      col: col,
      occupied: hasObject,
      itemName: _itemNameCtrl.text,
      occupiedAt: hasObject ? DateTime.now() : null,
    );

    if (!mounted) return;
    // Hide automatic banner that shows "Locker X: OCCUPIED/EMPTY"; details are
    // now available on demand via the status modal.
    debugPrint('Locker $lockerNo set to: ${hasObject ? 'OCCUPIED' : 'EMPTY'}');
  }

  Future<void> _handleLockerTap(int row, int col) async {
    final index = row * columnCount + col;
    if (_isUnlocked) {
      if (_unlockedIndex == index && !_doorIsClosed) {
        // Finish flow to payment and closing (do not send close directly here)
        _countdownTimer?.cancel();
        _barController.stop();
        await _finishCountdown();
        return;
      }
      return; // Ignore taps on other cells during unlock
    }
    setState(() {
      _selectedIndex = index; // Just select this locker
    });
  }

  Future<void> _sendLockerOpenRequest(int lockerNo,
      {int paymentCode = 0}) async {
    final payload = {
      "used_id": "sml001sar-1",
      "locker_addr": 1,
      "locker_no": lockerNo,
      "action": 3, // open
      "payment": paymentCode,
    };
    try {
      final res = await EncryptedWifiClient.sendEncryptedRequest(payload);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Open sent for locker $lockerNo: ${res.toString()}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Open failed for locker $lockerNo: $e')),
      );
    }
  }

  Future<void> _sendLockerCloseRequest(int lockerNo,
      {int paymentCode = 0}) async {
    final payload = {
      "used_id": "sml001sar-1",
      "locker_addr": 1,
      "locker_no": lockerNo,
      "action": 4, // close
      "payment": paymentCode,
    };
    try {
      final res = await EncryptedWifiClient.sendEncryptedRequest(payload);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Close sent for locker $lockerNo: ${res.toString()}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Close failed for locker $lockerNo: $e')),
      );
    }
  }

  Future<void> _manualCloseLocker() async {
    if (_unlockedIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No unlocked locker to close.')),
      );
      return;
    }

    final int lockerNo = _getLockerNumber(_unlockedIndex!);
    final bool? confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        title: const Text('Close Locker'),
        content: Text('Send CLOSE command for locker #$lockerNo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Close Now'),
          ),
        ],
      ),
    );

    if (confirm != true) {
      return;
    }

    // Align with HomePage close behavior by using payment code 4
    await _sendLockerCloseRequest(lockerNo, paymentCode: 4);
  }

  Future<_PaymentResult?> _promptPayment(
      {required int lockerNo, required double amount}) async {
    // Skip payment selection UI; auto-complete with no payment method
    final txn = 'NO-PAYMENT-${DateTime.now().millisecondsSinceEpoch}-$lockerNo';
    return _PaymentResult(
      methodCode: 0, // 0 = No Payment
      txnRef: txn,
      amount: amount,
    );
  }

  void _startUnlockCountdown({int paymentCode = 0}) {
    if (_selectedIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a locker first.')),
      );
      return;
    }

    if (_isUnlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('Locker ${_getLockerNumber(_unlockedIndex!)} confirmed!')),
      );
      return;
    }

    _countdownTimer?.cancel();
    _barController.reset();

    setState(() {
      _unlockedIndex = _selectedIndex; // Confirm the selected locker
      _isUnlocked = true;
      _remaining = _unlockDuration;
      _unlockStartedAt = DateTime.now();
      _paymentRequired = false;
    });

    // Send door OPEN command in access locker flow
    final int lockerNo = _getLockerNumber(_unlockedIndex!);
    unawaited(_sendLockerOpenRequest(lockerNo, paymentCode: paymentCode));

    _barController.forward();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _remaining -= const Duration(seconds: 1);
        if (_remaining <= Duration.zero) {
          timer.cancel();
          _barController.stop();
          _confirmLocker();
        }
      });
    });
  }

  Future<void> _confirmLocker() async {
    _countdownTimer?.cancel();
    _barController.stop();
    await _finishCountdown();
  }

  Future<void> _finishCountdown() async {
    final int? finishedIndex = _unlockedIndex;
    if (finishedIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No locker to finish.')),
      );
      return;
    }

    // Ask occupancy first (after user has interacted with locker)
    await _askOccupancyAndSet(finishedIndex);

    // Calculate usage and dynamic amount
    final DateTime startedAt = _unlockStartedAt ?? DateTime.now();
    final Duration usage = DateTime.now().difference(startedAt);
    final double amount = _calculateAmount(usage);

    // Require payment before closing
    final int lockerNo = _getLockerNumber(finishedIndex);
    final _PaymentResult? pr =
        await _promptPayment(lockerNo: lockerNo, amount: amount);
    if (pr == null) {
      // Log pending payment and enforce requirement
      final int minutes = (usage.inSeconds + 59) ~/ 60;
      final bool minimumApplied = (minutes * _perMinuteRate) < _minimumAmount;
      await HiveLockerService.logPayment(
        number: lockerNo,
        amount: amount,
        status: 'pending',
        txnRef: 'PENDING-${DateTime.now().millisecondsSinceEpoch}-$lockerNo',
        durationSeconds: usage.inSeconds,
        paidAt: DateTime.now(),
        minimumApplied: minimumApplied,
      );
      setState(() {
        _paymentRequired = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment required to close locker.')),
      );
      return; // Keep unlock state so user can try again
    }

    // Do not send door CLOSE command in access locker flow

    // Log successful payment
    final int minutes = (usage.inSeconds + 59) ~/ 60;
    final bool minimumApplied = (minutes * _perMinuteRate) < _minimumAmount;
    await HiveLockerService.logPayment(
      number: lockerNo,
      amount: pr.amount,
      status: 'success',
      txnRef: pr.txnRef,
      durationSeconds: usage.inSeconds,
      paidAt: DateTime.now(),
      minimumApplied: minimumApplied,
    );

    // Automatically close the locker when the countdown finishes
    await _sendLockerCloseRequest(lockerNo, paymentCode: 4);

    // Reset UI state and navigate
    setState(() {
      _unlockedIndex = null;
      _isUnlocked = false;
      _selectedIndex = null;
      _remaining = _unlockDuration;
      _unlockStartedAt = null;
      _paymentRequired = false;
    });

    // Navigator.of(context).pushReplacement(
    //   MaterialPageRoute(
    //     builder: (_) => Splashpage(
    //       next: ReceiptPage(
    //         lockerNo: lockerNo,
    //         amount: pr.amount,
    //         durationSeconds: usage.inSeconds,
    //         txnRef: pr.txnRef,
    //         methodCode: pr.methodCode,
    //         rowCount: rowCount,
    //         columnCount: columnCount,
    //       ),
    //     ),
    //   ),
    // );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final screenHeight = size.height;

    final double horizontalPadding = screenWidth * 0.05;
    final double verticalGap = screenHeight * 0.02;

    final double gridTargetWidth = screenWidth * 0.85;
    final double designGridWidth = _designLockerW * columnCount;
    double scale = gridTargetWidth / designGridWidth;
    if (scale > 1) scale = 1;
    final double lockerWidth = _designLockerW * scale;
    final double lockerHeight = _designLockerH * scale;

    final double h1 = screenWidth * 0.06;
    final double bodySm = screenWidth * 0.035;
    final double legendSm = screenWidth * 0.03;
    final double lockerNumberFs = screenWidth * 0.032;

    final double buttonWidth = screenWidth * 0.85;
    final double buttonHeight = screenHeight * 0.07;

    final double fieldWidth = math.min(320, screenWidth * 0.9);

    final String unlockBtnLabel = _isUnlocked
        ? (_paymentRequired ? 'Pay to Close' : 'Confirm Locker')
        : _selectedIndex == null
            ? 'Access Locker →'
            : 'Access Locker ${_getLockerNumber(_selectedIndex!)} →';

    int? selectedLockerNo =
        _selectedIndex != null ? _getLockerNumber(_selectedIndex!) : null;
    String selectedStatus = '';
    if (_selectedIndex != null) {
      final row = _selectedIndex! ~/ columnCount;
      final col = _selectedIndex! % columnCount;
      final occupied = lockerState[row][col];
      if (_unlockedIndex == _selectedIndex) {
        selectedStatus = 'Confirming';
      } else {
        selectedStatus = occupied ? 'Occupied' : 'Free';
      }
    }

    return NetworkAccessScope(
      externalAllowed: false,
      child: Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D47A1),
        centerTitle: true,
        title: const Text(
          'Locker',
          style: TextStyle(color: Color(0xFFE1F5FE), fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFFE1F5FE)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(0.50, 1.00),
            end: Alignment(0.50, -0.00),
            colors: [Color(0xFF1E88E5), Color(0xFF1565C0), Color(0xFF0D47A1)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(bottom: screenHeight * 0.1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: verticalGap * 2),
                Text(
                  _isUnlocked ? 'Confirmation' : 'Select a locker',
                  style: TextStyle(
                    color: const Color(0xFFE1F5FE),
                    fontSize: h1,
                    fontFamily: 'Cirka',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                // Removed auto-close toggle UI
                if (selectedLockerNo != null) ...[
                  SizedBox(height: verticalGap * 0.5),
                  InkWell(
                    onTap: () {
                      if (selectedLockerNo != null && selectedStatus.isNotEmpty) {
                        _showSelectedStatusModal(selectedLockerNo!, selectedStatus);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B3C88).withOpacity(0.6),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF90CAF9).withOpacity(0.6), width: 1),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.lock_outline, color: Color(0xFFFFF59D)),
                              const SizedBox(width: 8),
                              Text(
                                'Locker #$selectedLockerNo',
                                style: TextStyle(color: Colors.white, fontSize: bodySm, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _unlockedIndex == _selectedIndex
                                  ? const Color(0xFFE53935)
                                  : (selectedStatus == 'Occupied'
                                      ? const Color(0xFFFDD835)
                                      : const Color(0xFF90CAF9)),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              selectedStatus,
                              style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                SizedBox(height: verticalGap),

                /// Locker Grid
                Center(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: const Color(0xFFFFF59D),
                        width: 1.5 * scale,
                      ),
                    ),
                    child: Table(
                      border: TableBorder.all(
                        color: const Color(0xFFFFF59D),
                        width: 1.5 * scale,
                      ),
                      defaultColumnWidth: FixedColumnWidth(lockerWidth),
                      children: List.generate(rowCount, (rowIndex) {
                        return TableRow(
                          children: List.generate(columnCount, (colIndex) {
                            final int lockerNumber =
                                // Column-wise numbering: top-to-bottom down each column
                                colIndex * rowCount + rowIndex + 1;
                            final int currentIndex =
                                rowIndex * columnCount + colIndex;
                            final bool isOccupied =
                                lockerState[rowIndex][colIndex];
                            final bool isSelected =
                                _selectedIndex == currentIndex;
                            final bool isUnlocked =
                                _unlockedIndex == currentIndex;

                            Color cellColor;
                            if (isUnlocked) {
                              cellColor = const Color(0xFFE53935); // Confirmed locker
                            } else if (isOccupied) {
                              cellColor = const Color(0xFFFDD835); // Occupied
                            } else if (isSelected) {
                              cellColor = const Color(0xFF90CAF9); // Selected
                            } else {
                              cellColor = const Color(0xFFFFFDE7); // Free
                            }

                            return GestureDetector(
                              onTap: () => _handleLockerTap(rowIndex, colIndex),
                              child: Container(
                                height: lockerHeight,
                                decoration: BoxDecoration(
                                  color: cellColor,
                                  border: Border.all(color: const Color(0xFF0D47A1), width: 0.5 * scale),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '$lockerNumber',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: lockerNumberFs,
                                    fontFamily: 'Gilroy-SemiBold',
                                  ),
                                ),
                              ),
                            );
                          }),
                        );
                      }),
                    ),
                  ),
                ),
                SizedBox(height: verticalGap),

                /// Legend
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _legendSwatch(const Color(0xFFFDD835)),
                    Text('OCCUPIED', style: TextStyle(color: Colors.white, fontSize: legendSm, fontFamily: 'Gilroy-SemiBold')),
                    _legendSwatch(const Color(0xFFFFFDE7)),
                    Text('FREE', style: TextStyle(color: Colors.white, fontSize: legendSm, fontFamily: 'Gilroy-SemiBold')),
                    _legendSwatch(const Color(0xFFE53935)),
                    Text('CONFIRMING', style: TextStyle(color: Colors.white, fontSize: legendSm, fontFamily: 'Gilroy-SemiBold')),
                  ],
                ),

                SizedBox(height: verticalGap),

                /// Locker Details
                Text(
                  'Locker Details',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: h1,
                    fontFamily: 'Cirka',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: verticalGap * 0.5),
                Text(
                  'SIZE: 12W * 12H',
                  style: TextStyle(color: Colors.white, fontSize: bodySm),
                ),
                Text(
                  'MAX CAPACITY : 60 KG',
                  style: TextStyle(color: Colors.white, fontSize: bodySm),
                ),
                Text(
                  'LOCATION : JLN STADIUM, KOCHI',
                  style: TextStyle(color: Colors.white, fontSize: bodySm),
                ),

                SizedBox(height: verticalGap * 1.5),

                /// Item Name Field
                Center(
                  child: SizedBox(
                    width: fieldWidth,
                    child: TextField(
                      controller: _itemNameCtrl,
                      style: const TextStyle(color: Colors.white),
                      cursorColor: Colors.white,
                      decoration: InputDecoration(
                        labelText: 'ITEM NAME',
                        labelStyle: const TextStyle(color: Colors.white),
                        hintText: 'Enter item name...',
                        hintStyle: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                        ),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.08),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide:
                              const BorderSide(color: Colors.white, width: .5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide:
                              const BorderSide(color: Colors.white, width: .5),
                        ),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: verticalGap * 3),

                /// Unlock Button
                /// Unlock Button + Countdown Bar
                Center(
                  child: Column(
                    children: [
                      SizedBox(
                        width: buttonWidth,
                        height: buttonHeight,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isUnlocked
                                ? const Color(0xFFF05E4B)
                                : _selectedIndex != null
                                    ? const Color(0xFFFDD835)
                                    : Colors.grey.shade400,
                            foregroundColor: const Color(0xFF161616),
                            shape: const RoundedRectangleBorder(),
                            elevation: 0,
                          ),
                          onPressed: _selectedIndex != null
                              ? (_isUnlocked
                                  ? _confirmLocker
                                  : _startUnlockCountdown)
                              : null,
                          child: Text(
                            unlockBtnLabel,
                            style: TextStyle(
                              fontSize: screenWidth * 0.04,
                              fontFamily: 'Gilroy-SemiBold',
                            ),
                          ),
                        ),
                      ),
                      if (_isUnlocked) ...[
                        ClipRect(
                          child: AnimatedBuilder(
                            animation: _barController,
                            builder: (context, child) {
                              double progress =
                                  1 - _barController.value; // 1 → 0
                              double animatedWidth = buttonWidth * progress;

                              return Center(
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Container(
                                      width: buttonWidth,
                                      height: 22,
                                      color: Colors.transparent, // Background
                                    ),
                                    Container(
                                      width: animatedWidth,
                                      height: 22,
                                      color: const Color(0xFFEF6C00),
                                      alignment: Alignment.center,
                                      child: Text(
                                        '${_remaining.inSeconds}s left to lock',
                                        style: const TextStyle(
                                          color: Color(0xFFFCE2DD),
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _unlockedIndex != null && !_paymentRequired
                              ? () async {
                                  await _askOccupancyAndSet(_unlockedIndex!);
                                }
                              : null,
                          child: const Text('Set Occupancy'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _unlockedIndex != null && !_paymentRequired
                              ? _manualCloseLocker
                              : null,
                          child: const Text('Close Locker Now'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  Future<void> _showSelectedStatusModal(int lockerNo, String status) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Locker #$lockerNo'),
        content: Text('Status: ${status.toUpperCase()}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _legendSwatch(Color c) => Container(
        width: 28,
        height: 15,
        color: c,
      );
}
