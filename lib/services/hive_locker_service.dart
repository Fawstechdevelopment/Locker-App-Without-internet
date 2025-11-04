import 'package:hive_flutter/hive_flutter.dart';

class HiveLockerService {
  static const String boxName = 'lockersBox';

  /// Initialize Hive and open the lockers box. Seed if empty.
  static Future<void> initAndSeed({required int rows, required int cols}) async {
    await Hive.initFlutter();
    final box = await Hive.openBox(boxName);
    if (box.isEmpty) {
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          final int number = c * rows + r + 1; // column-wise numbering
          final String key = 'L$number';
          await box.put(key, {
            'number': number,
            'row': r,
            'col': c,
            'occupied': false,
            'itemName': '',
          });
        }
      }
    }
  }

  /// Load occupancy grid from Hive box into a rows x cols boolean matrix
  static Future<List<List<bool>>> loadLockerState({required int rows, required int cols}) async {
    final box = await Hive.openBox(boxName);
    final List<List<bool>> grid = List.generate(rows, (_) => List.generate(cols, (_) => false));
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final int number = c * rows + r + 1; // column-wise numbering
        final String key = 'L$number';
        final data = box.get(key) as Map?;
        final bool occupied = (data != null && data['occupied'] == true);
        grid[r][c] = occupied;
      }
    }
    return grid;
  }

  /// Update locker record occupancy and optional item name (preserve existing fields)
  static Future<void> updateLocker({
    required int number,
    required int row,
    required int col,
    required bool occupied,
    String? itemName,
    DateTime? occupiedAt,
  }) async {
    final box = await Hive.openBox(boxName);
    final String key = 'L$number';
    final Map existing = (box.get(key) as Map?) ?? {};
    // Determine occupiedAt field: set now if becoming occupied, clear if empty
    String? nextOccupiedAtIso;
    if (occupied) {
      nextOccupiedAtIso = (occupiedAt ?? DateTime.now()).toIso8601String();
    } else {
      nextOccupiedAtIso = null;
    }
    await box.put(key, {
      ...existing,
      'number': number,
      'row': row,
      'col': col,
      'occupied': occupied,
      'itemName': itemName ?? existing['itemName'] ?? '',
      'occupiedAt': nextOccupiedAtIso,
    });
  }

  /// Log payment info for a locker
  static Future<void> logPayment({
    required int number,
    required double amount,
    required String status, // 'success' | 'pending' | 'failed'
    required String txnRef,
    required int durationSeconds,
    required DateTime paidAt,
    bool? minimumApplied,
  }) async {
    final box = await Hive.openBox(boxName);
    final String key = 'L$number';
    final Map existing = (box.get(key) as Map?) ?? {};
    await box.put(key, {
      ...existing,
      'lastPaymentAmount': amount,
      'lastPaymentStatus': status,
      'lastPaymentTxnRef': txnRef,
      'lastPaymentDurationSeconds': durationSeconds,
      'lastPaymentAt': paidAt.toIso8601String(),
      if (minimumApplied != null) 'lastPaymentMinimumApplied': minimumApplied,
    });
  }

  /// Return a sorted list of occupied lockers with basic details
  static Future<List<Map<String, dynamic>>> getOccupiedLockers() async {
    final box = await Hive.openBox(boxName);
    final List<Map<String, dynamic>> result = [];
    for (final key in box.keys) {
      final data = box.get(key) as Map?;
      if (data != null && data['occupied'] == true) {
        DateTime? occupiedAt;
        final when = data['occupiedAt'];
        if (when is String && when.isNotEmpty) {
          occupiedAt = DateTime.tryParse(when);
        }
        result.add({
          'number': data['number'] ?? 0,
          'itemName': data['itemName'] ?? '',
          'row': data['row'] ?? 0,
          'col': data['col'] ?? 0,
          'occupiedAt': occupiedAt,
        });
      }
    }
    result.sort((a, b) => (a['number'] as int).compareTo(b['number'] as int));
    return result;
  }

  /// Get recent payment history entries from per-locker records.
  /// Each entry contains: number, amount, status, txnRef, durationSeconds, paidAt.
  static Future<List<Map<String, dynamic>>> getPaymentHistory() async {
    final box = await Hive.openBox(boxName);
    final List<Map<String, dynamic>> payments = [];
    for (final key in box.keys) {
      final data = box.get(key) as Map?;
      if (data == null) continue;
      final txnRef = data['lastPaymentTxnRef'];
      final amount = data['lastPaymentAmount'];
      final status = data['lastPaymentStatus'];
      final when = data['lastPaymentAt'];
      if (txnRef != null && amount != null && status != null && when != null) {
        DateTime? paidAt;
        try {
          paidAt = DateTime.tryParse(when as String? ?? '') ?? DateTime.now();
        } catch (_) {
          paidAt = DateTime.now();
        }
        payments.add({
          'number': data['number'] ?? 0,
          'amount': (amount is num) ? amount.toDouble() : 0.0,
          'status': status,
          'txnRef': txnRef,
          'durationSeconds': data['lastPaymentDurationSeconds'] ?? 0,
          'paidAt': paidAt,
          'minimumApplied': data['lastPaymentMinimumApplied'] == true,
        });
      }
    }
    payments.sort((a, b) => (b['paidAt'] as DateTime).compareTo(a['paidAt'] as DateTime));
    return payments;
  }
}