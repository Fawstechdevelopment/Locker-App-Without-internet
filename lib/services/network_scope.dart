import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:locker/services/network_policy.dart';

/// Widget that automatically enforces network access policy for its subtree.
///
/// - When `externalAllowed` is true, mobile data (external HTTP) is permitted
///   while this widget is mounted.
/// - When false, only local/LAN requests are permitted and external HTTP is
///   blocked by the global HTTP guard.
class NetworkAccessScope extends StatefulWidget {
  final bool externalAllowed;
  final Widget child;

  const NetworkAccessScope({
    super.key,
    required this.externalAllowed,
    required this.child,
  });

  @override
  State<NetworkAccessScope> createState() => _NetworkAccessScopeState();
}

class _NetworkAccessScopeState extends State<NetworkAccessScope> {
  Future<void> _applyPolicy(bool allowed) async {
    // Align Firestore network state with externalAllowed
    if (!kIsWeb) {
      try {
        if (allowed) {
          await FirebaseFirestore.instance.enableNetwork();
        } else {
          await FirebaseFirestore.instance.disableNetwork();
        }
      } catch (_) {
        // Silently ignore if Firestore not initialized or not available
      }
    }
  }

  Future<void> _applyCurrentPolicy() async {
    await _applyPolicy(NetworkPolicy.instance.isExternalAllowed);
  }

  @override
  void initState() {
    super.initState();
    NetworkPolicy.instance.pushExternalAllowed(widget.externalAllowed);
    // Apply to Firestore network
    unawaited(_applyPolicy(widget.externalAllowed));
  }

  @override
  void didUpdateWidget(covariant NetworkAccessScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalAllowed != widget.externalAllowed) {
      // Replace the top-of-stack policy for this scope
      NetworkPolicy.instance.popExternalAllowed();
      NetworkPolicy.instance.pushExternalAllowed(widget.externalAllowed);
      // Apply updated policy
      unawaited(_applyPolicy(widget.externalAllowed));
    }
  }

  @override
  void dispose() {
    NetworkPolicy.instance.popExternalAllowed();
    // Apply whatever the current global policy is after pop
    unawaited(_applyCurrentPolicy());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}