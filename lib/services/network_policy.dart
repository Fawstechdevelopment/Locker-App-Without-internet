class NetworkPolicy {
  NetworkPolicy._();
  static final NetworkPolicy instance = NetworkPolicy._();

  bool _externalAllowed = false;
  final List<bool> _allowedStack = [];

  bool get isExternalAllowed => _externalAllowed;

  void enableExternalNetwork() {
    _externalAllowed = true;
  }

  void disableExternalNetwork() {
    _externalAllowed = false;
  }

  /// Push a new external network allowance state for the current UI scope.
  void pushExternalAllowed(bool allowed) {
    _allowedStack.add(allowed);
    _externalAllowed = allowed;
  }

  /// Pop the current UI scope's external network allowance, restoring previous.
  void popExternalAllowed() {
    if (_allowedStack.isNotEmpty) {
      _allowedStack.removeLast();
    }
    _externalAllowed = _allowedStack.isNotEmpty ? _allowedStack.last : false;
  }

  /// Temporarily allow external network for the duration of [action].
  /// Restores the previous state afterward.
  Future<T> runWithExternalNetwork<T>(Future<T> Function() action) async {
    pushExternalAllowed(true);
    try {
      return await action();
    } finally {
      popExternalAllowed();
    }
  }
}