import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../auth/session_store.dart';
import '../config/environment.dart';

enum TaxiSocketState { disconnected, connecting, connected, reconnecting }

class TaxiSocket {
  TaxiSocket._();
  static final TaxiSocket instance = TaxiSocket._();

  final SessionStore _sessionStore = SessionStore.instance;
  final StreamController<Map<String, dynamic>> _events =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<TaxiSocketState> _states =
      StreamController<TaxiSocketState>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  Completer<void>? _readyCompleter;
  bool _shouldReconnect = false;
  int _reconnectAttempt = 0;
  TaxiSocketState _state = TaxiSocketState.disconnected;
  FutureOr<void> Function()? onSessionReplaced;

  Stream<Map<String, dynamic>> get events => _events.stream;
  Stream<TaxiSocketState> get states => _states.stream;
  TaxiSocketState get state => _state;
  bool get isConnected => _state == TaxiSocketState.connected;

  Future<void> connect() async {
    if (isConnected) return;
    final pending = _readyCompleter;
    if (pending != null && !pending.isCompleted) return pending.future;

    _shouldReconnect = true;
    _readyCompleter = Completer<void>();
    await _open();
    return _readyCompleter!.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        throw TimeoutException('Taxi WebSocket connection timeout');
      },
    );
  }

  Future<void> _open() async {
    _reconnectTimer?.cancel();
    await _subscription?.cancel();
    await _channel?.sink.close();

    final token = await _sessionStore.accessToken;
    if (token == null || token.isEmpty) {
      _setState(TaxiSocketState.disconnected);
      _completeReadyError(StateError('Missing access token'));
      return;
    }

    _setState(_reconnectAttempt == 0
        ? TaxiSocketState.connecting
        : TaxiSocketState.reconnecting);
    final uri = Uri.parse(Environment.taxiWebSocketUrl).replace(
      queryParameters: {'token': token},
    );

    try {
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;
      _subscription = channel.stream.listen(
        _onRawMessage,
        onError: (_) => _handleDisconnect(),
        onDone: _handleDisconnect,
        cancelOnError: false,
      );
    } catch (error) {
      _completeReadyError(error);
      _scheduleReconnect();
    }
  }

  void _onRawMessage(dynamic raw) {
    try {
      final event = jsonDecode(raw.toString()) as Map<String, dynamic>;
      final type = event['type']?.toString();
      if (type == 'PING') {
        _channel?.sink.add(jsonEncode({'type': 'PONG'}));
        return;
      }
      if (type == 'SESSION_REPLACED') {
        _events.add(event);
        _shouldReconnect = false;
        close();
        onSessionReplaced?.call();
        return;
      }
      if (type == 'CONN_OK') {
        _reconnectAttempt = 0;
        _setState(TaxiSocketState.connected);
        final ready = _readyCompleter;
        if (ready != null && !ready.isCompleted) ready.complete();
      }
      _events.add(event);
    } catch (_) {
      _events.add(const {
        'type': 'ERROR',
        'error': 'Réponse temps réel invalide.',
      });
    }
  }

  Future<void> send(Map<String, dynamic> payload) async {
    if (!isConnected) await connect();
    _channel?.sink.add(jsonEncode(payload));
  }

  Future<void> reconnectWithFreshToken() async {
    if (!_shouldReconnect) return;
    _reconnectAttempt = 0;
    _readyCompleter = Completer<void>();
    await _open();
  }

  void _handleDisconnect() {
    _setState(TaxiSocketState.disconnected);
    if (_shouldReconnect) _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (!_shouldReconnect || _reconnectTimer?.isActive == true) return;
    const delays = [1, 2, 5, 10, 30];
    final index = _reconnectAttempt.clamp(0, delays.length - 1);
    final delay = Duration(seconds: delays[index]);
    _reconnectAttempt++;
    _reconnectTimer = Timer(delay, _open);
  }

  Future<void> close() async {
    _shouldReconnect = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
    _readyCompleter = null;
    _reconnectAttempt = 0;
    _setState(TaxiSocketState.disconnected);
  }

  void _setState(TaxiSocketState state) {
    _state = state;
    _states.add(state);
  }

  void _completeReadyError(Object error) {
    final ready = _readyCompleter;
    if (ready != null && !ready.isCompleted) ready.completeError(error);
  }
}
