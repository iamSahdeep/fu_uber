import 'dart:async';

class WebSocketClient {
  final StreamController<String> _controller = StreamController<String>.broadcast();

  Stream<String> get stream => _controller.stream;

  void connect(String url) {
    print('WebSocket Connecting to $url');
  }

  void send(String message) {
    print('WebSocket Send: $message');
  }

  void close() {
    _controller.close();
  }
}
