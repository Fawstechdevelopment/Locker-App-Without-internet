// ignore_for_file: file_names, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:locker/HomePage.dart';

class LockedSuccessfullyPage extends StatefulWidget {
  final int rowCount;
  final int columnCount;
  final int selectedLockerIndex; // The locker number to highlight

  const LockedSuccessfullyPage({
    super.key,
    required this.rowCount,
    required this.columnCount,
    required this.selectedLockerIndex,
  });

  @override
  State<LockedSuccessfullyPage> createState() => _LockedSuccessfullyPageState();
}

class _LockedSuccessfullyPageState extends State<LockedSuccessfullyPage> {
  @override
  void initState() {
    super.initState();
    // Navigate to Home after a short delay
    Future.delayed(const Duration(seconds: 2), () {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const Homepage()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final screenWidth = size.width;
    final screenHeight = size.height;

    // Grid scaling
    const double designLockerW = 55.67;
    const double designLockerH = 50.66;
    final double gridTargetWidth = screenWidth * 0.85;
    final double designGridWidth = designLockerW * widget.columnCount;
    double scale = gridTargetWidth / designGridWidth;
    if (scale > 1) scale = 1;
    final double lockerWidth = designLockerW * scale;
    final double lockerHeight = designLockerH * scale;

    // Styles
    final double horizontalPadding = screenWidth * 0.05;
    final double verticalGap = screenHeight * 0.02;
    final double gridBorderWidth = math.max(1.0, 2.0 * scale);
    final double lockerNumberFs = screenWidth * 0.03;
    final double h1 = screenWidth * 0.06;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(0.50, 1.00),
            end: Alignment(0.50, -0.00),
            colors: [Color(0xFF06C270), Color(0xFF83E0B8)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(vertical: verticalGap),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  /// Locker Grid
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: const Color(0xFFFFF59D),
                        width: gridBorderWidth,
                      ),
                    ),
                    child: Table(
                      border: TableBorder.all(
                        color: const Color(0xFFFFF59D),
                        width: gridBorderWidth,
                      ),
                      defaultColumnWidth: FixedColumnWidth(lockerWidth),
                      children: List.generate(widget.rowCount, (rowIndex) {
                        return TableRow(
                          children: List.generate(widget.columnCount, (colIndex) {
                            final int lockerNumber =
                                // Column-wise numbering: top-to-bottom down each column
                                colIndex * widget.rowCount + rowIndex + 1;
                            final bool isSelected =
                                lockerNumber == widget.selectedLockerIndex;

                            return Container(
                              height: lockerHeight,
                              color: isSelected
                                  ? const Color(0xFF42A5F5) // BLUE for selected
                                  : Colors.white,
                              alignment: Alignment.center,
                              child: Text(
                                '$lockerNumber',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: lockerNumberFs,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            );
                          }),
                        );
                      }),
                    ),
                  ),

                  SizedBox(height: verticalGap * 2),

                  /// Success Text
                  Text(
                    'Locked Successfully!',
                    style: TextStyle(
                      color: const Color(0xFF3D3D3D),
                      fontSize: h1,
                      fontWeight: FontWeight.w700,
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
}
