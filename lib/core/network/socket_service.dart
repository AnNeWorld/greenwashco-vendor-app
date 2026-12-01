import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:greenwashco_vendor/app/core/config/app_config.dart';

class SocketService {
  static const String _orderUpdateEvent = 'orderUpdate';

  // Listen to every casing/naming variant the backend might emit.
  // Backend version differences commonly produce different event names.
  static const List<String> _newOrderEvents = [
    'NEW_ORDER',
    'new_order',
    'newOrder',
    'orderCreated',
    'ORDER_CREATED',
    'order_created',
  ];

  io.Socket? _socket;
  bool _initialized = false;
  String? _currentRoom;
  final List<Map<String, dynamic>> _emitQueue = [];

  // Synchronous — _socket is assigned before returning, so callers can
  // register event listeners (via onOrderUpdate / onNewOrder) immediately.
  void connect() {
    if (_initialized && (_socket?.connected ?? false)) return;

    final baseUrl = AppConfig.socketBaseUrl;

    _socket?.disconnect();
    _socket?.dispose();

    _socket = io.io(
      baseUrl,
      <String, dynamic>{
        'transports': ['websocket', 'polling'],
        'autoConnect': true,
        'reconnection': true,
        'reconnectionAttempts': 999999, // effectively infinite
        'reconnectionDelay': 1000,
        'reconnectionDelayMax': 10000, // cap backoff at 10 s
        'timeout': 20000,
        'pingInterval': 25000, // keep-alive ping every 25 s
        'pingTimeout': 10000, // consider disconnected if no pong in 10 s
      },
    );

    _socket!.onConnect((_) {
      debugPrint('✅ Socket connected to $baseUrl');
      // Re-join on EVERY connect — reconnect is a new server session.
      if (_currentRoom != null) {
        _socket!.emit('join', _currentRoom);
        debugPrint('🔄 Rejoined room: $_currentRoom');
      }
      _flushQueue();
    });

    _socket!.onConnectError((data) => debugPrint('❌ Socket connect error: $data'));
    _socket!.onError((data) => debugPrint('❌ Socket error: $data'));
    _socket!.onReconnect((_) => debugPrint('🔄 Socket reconnected'));
    _socket!.onDisconnect((reason) => debugPrint('🔌 Socket disconnected: $reason'));

    // Log ALL events so we can see the exact names the backend emits.
    _socket!.onAny((event, data) {
      debugPrint('📡 Socket event: "$event" data: $data');
    });

    _initialized = true;
  }

  void _flushQueue() {
    if (_emitQueue.isEmpty) return;
    final items = List<Map<String, dynamic>>.from(_emitQueue);
    _emitQueue.clear();
    for (final item in items) {
      _emit(item['event'], item['data']);
    }
  }

  void joinRetailerRoom(String userId) {
    _currentRoom = 'retailer_$userId';
    _emit('join', _currentRoom);
    debugPrint('🏢 Joining retailer room: $_currentRoom');
  }

  void onOrderUpdate(void Function(dynamic) callback) {
    _socket?.on(_orderUpdateEvent, callback);
  }

  void offOrderUpdate() {
    _socket?.off(_orderUpdateEvent);
  }

  void onNewOrder(void Function(dynamic) callback) {
    for (final event in _newOrderEvents) {
      _socket?.on(event, callback);
    }
  }

  void offNewOrder() {
    for (final event in _newOrderEvents) {
      _socket?.off(event);
    }
  }

  void _emit(String event, dynamic data) {
    if (_socket == null || !(_socket?.connected ?? false)) {
      _emitQueue.add({'event': event, 'data': data});
      return;
    }
    _socket!.emit(event, data);
  }

  void dispose() {
    _socket?.dispose();
    _socket = null;
    _initialized = false;
  }
}

final socketServiceProvider = Provider<SocketService>((ref) {
  final service = SocketService();
  service.connect(); // synchronous — _socket non-null before returning
  ref.onDispose(service.dispose);
  return service;
});
