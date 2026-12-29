import 'dart:convert';
import 'dart:typed_data';

import 'package:cafe_date_mobile/features/chat/data/datasources/chat_events.dart';
import 'package:cafe_date_mobile/features/chat/data/repositories/chat_repository.dart';
import 'package:cafe_date_mobile/features/chat/presentation/pages/chat_thread_page.dart';
import 'package:cafe_date_mobile/features/chat/providers/chat_providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a failed write keeps the text and retry uses the same ID', (
    tester,
  ) async {
    final adapter = _ChatAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://cafedate.test/api'))
      ..httpClientAdapter = adapter;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(ChatRepository(dio)),
          chatConnectionProvider.overrideWith((ref) {
            final events = ChatEvents(dio);
            ref.onDispose(events.dispose);
            return events;
          }),
          chatEventsProvider.overrideWith((ref) => const Stream.empty()),
        ],
        child: const MaterialApp(home: ChatThreadPage(conversationId: 'qa')),
      ),
    );
    await tester.pumpAndSettle();
    final composer = find.byKey(const ValueKey('chat-compose'));
    final send = find.byKey(const ValueKey('chat-send'));
    await tester.enterText(composer, 'Hello from the CafeDate app');
    await tester.pump();
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(composer).controller!.text,
      'Hello from the CafeDate app',
    );
    expect(adapter.requestIds, hasLength(1));

    await tester.showKeyboard(composer);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(adapter.requestIds, hasLength(2));
    expect(adapter.requestIds.last, adapter.requestIds.first);
    expect(tester.widget<TextField>(composer).controller!.text, isEmpty);
    expect(find.text('Hello from the CafeDate app'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    dio.close();
  });
}

class _ChatAdapter implements HttpClientAdapter {
  final requestIds = <String>[];
  final _messages = <Map<String, dynamic>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    if (path.endsWith('/presence')) return _json([]);
    if (path.endsWith('/qa/messages')) {
      return _json({
        'thread': {
          'conversationId': 'qa',
          'peerId': 'participant',
          'firstName': 'Peer',
          'state': 'Active',
          'incomingRequest': false,
          'isMuted': false,
          'restricted': false,
          'lastSequence': _messages.length,
          'readThrough': 0,
          'peerReadThrough': 0,
          'peerDeliveredThrough': 0,
          'unread': 0,
        },
        'messages': _messages,
        'hasMore': false,
      });
    }
    if (path.endsWith('/qa/text')) {
      final data = options.data as Map<String, dynamic>;
      requestIds.add(data['requestId'] as String);
      if (requestIds.length == 1) return _json({'title': 'Try again'}, 503);
      _messages.add({
        'sequence': 1,
        'mine': true,
        'kind': 'Text',
        'text': data['text'],
        'deleted': false,
      });
      return _json({'conversationId': 'qa', 'sequence': 1});
    }
    throw StateError('Unexpected endpoint: $path');
  }

  ResponseBody _json(Object body, [int status = 200]) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}
