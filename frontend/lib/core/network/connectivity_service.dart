import 'dart:async';
import 'dart:io';
import 'package:fintrack/core/config/backend_config.dart';

class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;

  ConnectivityService._internal();

  late final StreamController<bool> _controller = StreamController<bool>.broadcast(
    onListen: _startMonitoring,
    onCancel: _stopMonitoring,
  );
  bool _isConnected = false;
  Timer? _timer;
  Future<void>? _inFlightCheck;

  Stream<bool> get onConnectivityChanged => _controller.stream;
  bool get isConnected => _isConnected;

  void _startMonitoring() {
    if (_timer != null) return;
    _checkStatus();
    // Poll infrequently only while active listeners exist to preserve battery.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _checkStatus());
  }

  void _stopMonitoring() {
    _timer?.cancel();
    _timer = null;
  }

  Future<bool> checkConnection() async {
    await _checkStatus();
    return _isConnected;
  }

  Future<void> _checkStatus() async {
    if (_inFlightCheck != null) {
      return _inFlightCheck!;
    }
    final completer = Completer<void>();
    _inFlightCheck = completer.future;
    try {
      final configuredHost = Uri.tryParse(BackendConfig.baseUrl)?.host;
      final host = (configuredHost != null && configuredHost.isNotEmpty)
          ? configuredHost
          : 'one.one.one.one';
      final result = await InternetAddress.lookup(host)
          .timeout(const Duration(seconds: 3));
      final connected = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      if (connected != _isConnected) {
        _isConnected = connected;
        if (!_controller.isClosed) {
          _controller.add(_isConnected);
        }
      }
    } catch (_) {
      if (_isConnected) {
        _isConnected = false;
        if (!_controller.isClosed) {
          _controller.add(false);
        }
      }
    } finally {
      _inFlightCheck = null;
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  void dispose() {
    _stopMonitoring();
    if (!_controller.isClosed) {
      _controller.close();
    }
  }
}
