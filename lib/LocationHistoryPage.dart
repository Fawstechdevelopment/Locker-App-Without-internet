// ignore_for_file: file_names

import 'package:flutter/material.dart';
import 'services/hive_locker_service.dart';

class LocationHistoryPage extends StatefulWidget {
  const LocationHistoryPage({super.key});

  @override
  State<LocationHistoryPage> createState() => _LocationHistoryPageState();
}

class _LocationHistoryPageState extends State<LocationHistoryPage> {
  List<Map<String, dynamic>> _entries = [];
  bool _loading = true;

  // For now, a single hardware address is used throughout the app payloads.
  // If multiple sites are used later, this can be extended to group by address.
  final int _lockerAddr = 1;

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

  int get _totalSessions => _entries.length;

  int get _distinctLockersUsed {
    final s = <int>{};
    for (final e in _entries) {
      final n = e['number'] as int?;
      if (n != null) s.add(n);
    }
    return s.length;
  }

  Duration get _totalDuration {
    int seconds = 0;
    for (final e in _entries) {
      seconds += (e['durationSeconds'] as int?) ?? 0;
    }
    return Duration(seconds: seconds);
  }

  double get _totalAmount {
    double sum = 0.0;
    for (final e in _entries) {
      final a = e['amount'];
      if (a is num) sum += a.toDouble();
    }
    return sum;
  }

  String _formatDuration(Duration d) {
    final int h = d.inHours;
    final int m = d.inMinutes % 60;
    final int s = d.inSeconds % 60;
    if (h > 0) return '${h}h ${m}m ${s}s';
    if (m > 0) return '${m}m ${s}s';
    return '${s}s';
  }

  @override
  Widget build(BuildContext context) {
    final totalDurationStr = _formatDuration(_totalDuration);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Location History'),
        backgroundColor: const Color(0xFF0D47A1),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _buildContent(totalDurationStr),
    );
  }

  Widget _buildContent(String totalDurationStr) {
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Place Details',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  _kv('Locker Address', '#$_lockerAddr'),
                  _kv('Lockers Used', _distinctLockersUsed.toString()),
                  _kv('Sessions Recorded', _totalSessions.toString()),
                  _kv('Total Time Spent', totalDurationStr),
                  _kv('Total Amount', '₹${_totalAmount.toStringAsFixed(2)}'),
                ],
              ),
            ),
          ),
        ),

        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.0),
          child: Text(
            'Session Details',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 6),

        if (_entries.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.0),
            child: Text('No recorded sessions yet'),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _entries.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final e = _entries[index];
              final int lockerNo = e['number'] as int? ?? 0;
              final int durationSec = (e['durationSeconds'] as int?) ?? 0;
              final String durationStr = _formatDuration(Duration(seconds: durationSec));
              final paidAt = e['paidAt'] as DateTime?;
              final whenStr = paidAt != null
                  ? '${paidAt.year}-${paidAt.month.toString().padLeft(2, '0')}-${paidAt.day.toString().padLeft(2, '0')} ${paidAt.hour.toString().padLeft(2, '0')}:${paidAt.minute.toString().padLeft(2, '0')}'
                  : '';
              final status = (e['status'] as String?) ?? 'unknown';
              final amount = (e['amount'] as double?) ?? 0.0;
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF1565C0),
                  child: Text(
                    'L$lockerNo',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
                title: Text('₹${amount.toStringAsFixed(2)} • $status • $durationStr'),
                subtitle: Text('Locker #$lockerNo • $whenStr\nTxn: ${e['txnRef'] ?? ''}'),
                isThreeLine: true,
              );
            },
          ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: Colors.black54)),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}