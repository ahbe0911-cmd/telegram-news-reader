import 'dart:async';
import 'package:flutter/foundation.dart';

enum TelegramConnectionState { reconnecting, connected }

/// Tracks the native connection event rather than guessing from auth status.
final class ConnectionHealthMonitor extends ValueNotifier<TelegramConnectionState> {
  ConnectionHealthMonitor() : super(TelegramConnectionState.reconnecting);
  DateTime? _unhealthySince;
  bool _closed = false;

  void update(String? state) {
    if (_closed) return;
    if (state == 'connectionStateReady') {
      _unhealthySince = null;
      value = TelegramConnectionState.connected;
    } else {
      _unhealthySince ??= DateTime.now();
      value = TelegramConnectionState.reconnecting;
    }
  }

  void reset() {
    if (_closed) return;
    _unhealthySince = DateTime.now();
    value = TelegramConnectionState.reconnecting;
  }

  /// All callers share the current reconnect window; later channels do not
  /// restart a separate four-second timer for each queued request.
  Future<bool> waitForConnection() async {
    if (_closed) return false;
    if (value == TelegramConnectionState.connected) return true;
    final since = _unhealthySince ??= DateTime.now();
    final remaining = const Duration(seconds: 4) - DateTime.now().difference(since);
    if (remaining <= Duration.zero) return false;
    final ready = Completer<bool>();
    void listener() {
      if (value == TelegramConnectionState.connected && !ready.isCompleted) {
        ready.complete(true);
      }
    }
    addListener(listener);
    try {
      return await ready.future.timeout(remaining, onTimeout: () => false);
    } finally {
      if (!_closed) removeListener(listener);
    }
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
