// ignore_for_file: file_names

import 'package:flutter/material.dart';
import 'package:locker/services/hive_locker_service.dart';

class PaymentHistoryPage extends StatefulWidget {
  const PaymentHistoryPage({super.key});

  @override
  State<PaymentHistoryPage> createState() => _PaymentHistoryPageState();
}

class _PaymentHistoryPageState extends State<PaymentHistoryPage> {
  List<Map<String, dynamic>> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await HiveLockerService.getPaymentHistory();
    if (!mounted) return;
    setState(() {
      _entries = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment History'),
        backgroundColor: const Color(0xFF0D47A1),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _entries.isEmpty
              ? const Center(child: Text('No payments yet'))
              : ListView.separated(
                  itemCount: _entries.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final e = _entries[index];
                    final paidAt = e['paidAt'] as DateTime?;
                    final int durationSec = (e['durationSeconds'] as int?) ?? 0;
                    final String durationStr = _formatDuration(Duration(seconds: durationSec));
                    final bool minimumApplied = (e['minimumApplied'] as bool?) ?? false;
                    final whenStr = paidAt != null
                        ? '${paidAt.year}-${paidAt.month.toString().padLeft(2, '0')}-${paidAt.day.toString().padLeft(2, '0')} ${paidAt.hour.toString().padLeft(2, '0')}:${paidAt.minute.toString().padLeft(2, '0')}'
                        : '';
                    final String line1 = minimumApplied
                        ? 'Duration: $durationStr • Minimum charge applied'
                        : 'Duration: $durationStr';
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF1565C0),
                        child: Text(
                          'L${e['number'] ?? ''}',
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                      title: Text('₹${(e['amount'] as double).toStringAsFixed(2)} • ${e['status']}'),
                      subtitle: Text('$line1\n$whenStr\n${e['txnRef'] ?? ''}'),
                      isThreeLine: true,
                      // Move duration into subtitle alongside date/time, remove trailing
                    );
                  },
                ),
    );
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
}