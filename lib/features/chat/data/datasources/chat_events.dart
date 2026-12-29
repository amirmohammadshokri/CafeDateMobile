import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/chat_models.dart';

class ChatEvent {
  const ChatEvent({this.conversationId, this.activity, this.active = false});

  final String? conversationId;
  final String? activity;
  final bool active;
}

class ChatEvents {
  ChatEvents(this._dio);

  final Dio _dio;
  final _events = StreamController<ChatEvent>.broadcast();
  final _cancel = CancelToken();
  Uri? _connection;
  Timer? _keepAlive;
  bool _closed = false;
  int _pollCount = 0;

  Stream<ChatEvent> get stream => _events.stream;

  Uri get _hub => Uri.base.resolve(_dio.options.baseUrl).resolve('/hubs/chat');

  Future<void> start() async {
    while (!_closed) {
      try {
        await _listen();
      } on DioException catch (error) {
        if (_closed) return;
        if (error.response?.statusCode == 401) return;
      } on FormatException {
        if (_closed) return;
      } finally {
        _disconnect();
      }
      if (_closed) return;
      // Reconcile from REST while the realtime connection is unavailable.
      _events.add(const ChatEvent());
      await Future<void>.delayed(const Duration(seconds: 5));
    }
  }

  Future<void> _listen() async {
    final response = await _dio.post<ChatJson>(
      _hub.replace(path: '${_hub.path}/negotiate').toString(),
      queryParameters: {'negotiateVersion': 1},
      cancelToken: _cancel,
    );
    final token = response.data?['connectionToken'];
    if (token is! String || _closed) return;
    final connection = _hub.replace(queryParameters: {'id': token});
    _connection = connection;
    await _poll(connection);
    await _write(connection, {'protocol': 'json', 'version': 1});
    if (_closed) return;
    _keepAlive = Timer.periodic(const Duration(seconds: 12), (_) {
      unawaited(_ping(connection));
    });
    _events.add(const ChatEvent());
    while (!_closed) {
      final response = await _poll(connection);
      if (_closed || response.statusCode == 204) return;
      for (final record in (response.data ?? '').split('\x1e')) {
        if (record.isEmpty) continue;
        final frame = jsonDecode(record) as ChatJson;
        if (frame['type'] == 7) return;
        if (frame['type'] != 1) continue;
        final target = frame['target'];
        if (target != 'ChatChanged' && target != 'ChatActivity') continue;
        final args = frame['arguments'] as List;
        final payload = args.first as ChatJson;
        _events.add(
          ChatEvent(
            conversationId: payload['conversationId'] as String?,
            activity: payload['kind'] as String?,
            active: payload['active'] == true,
          ),
        );
      }
    }
  }

  Future<Response<String>> _poll(Uri connection) => _dio.get<String>(
    connection.toString(),
    queryParameters: {
      '_': '${DateTime.now().millisecondsSinceEpoch}-${_pollCount++}',
    },
    options: Options(
      responseType: ResponseType.plain,
      // On the web the connection timer also covers waiting for headers.
      connectTimeout: const Duration(seconds: 100),
      receiveTimeout: const Duration(seconds: 100),
    ),
    cancelToken: _cancel,
  );

  Future<void> activity(String id, String kind, bool active) async {
    final connection = _connection;
    if (connection == null || _closed) return;
    try {
      await _write(connection, {
        'type': 1,
        'target': 'Activity',
        'arguments': [id, kind, active],
      });
    } on DioException {
      // Activity is ephemeral. Chat messages use the regular REST writes.
    }
  }

  Future<void> _ping(Uri connection) async {
    try {
      await _write(connection, {'type': 6});
    } on DioException {
      // The polling loop reconnects if the transport has closed.
    }
  }

  Future<void> _write(Uri connection, ChatJson frame) async {
    await _dio.post<void>(
      connection.toString(),
      data: '${jsonEncode(frame)}\x1e',
      options: Options(contentType: 'text/plain; charset=UTF-8'),
      cancelToken: _cancel,
    );
  }

  void _disconnect() {
    _keepAlive?.cancel();
    _keepAlive = null;
    final connection = _connection;
    _connection = null;
    if (connection != null) {
      unawaited(_end(connection));
    }
  }

  Future<void> _end(Uri connection) async {
    try {
      await _dio.delete<void>(
        connection.toString(),
        options: Options(receiveTimeout: const Duration(seconds: 5)),
      );
    } on DioException {
      // The server expires abandoned connections as well.
    }
  }

  void dispose() {
    _closed = true;
    _cancel.cancel();
    _disconnect();
    unawaited(_events.close());
  }
}
