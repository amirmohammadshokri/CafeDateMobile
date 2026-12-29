import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/chat_models.dart';

class ChatRepository {
  const ChatRepository(this._dio);

  final Dio _dio;

  String _thread(String id) => '/chat/${Uri.encodeComponent(id)}';

  Future<List<ChatThread>> threads({
    bool requests = false,
    int skip = 0,
  }) async {
    final response = await _dio.get<List<dynamic>>(
      '/chat/threads',
      queryParameters: {'requests': requests, 'skip': skip},
    );
    return response.data!.cast<ChatJson>().map(ChatThread.fromJson).toList();
  }

  Future<({List<ChatPeer> peers, int nextSkip, bool hasMore})> matches({
    int skip = 0,
  }) async {
    final response = await _dio.get<ChatJson>(
      '/me/matches',
      queryParameters: {'skip': skip},
    );
    final result = response.data!;
    final items = (result['items'] as List).cast<ChatJson>();
    return (
      peers: [
        for (final item in items)
          if (item['profile'] case final ChatJson profile)
            ChatPeer.fromJson(profile),
      ],
      nextSkip: skip + items.length,
      hasMore: skip + items.length < (result['totalCount'] as int),
    );
  }

  Future<String> open(
    String peerId,
    String requestId, {
    String? introduction,
  }) async {
    final response = await _dio.post<ChatJson>(
      '/chat/open/${Uri.encodeComponent(peerId)}',
      data: {'requestId': requestId, 'introduction': introduction},
    );
    return response.data!['conversationId'] as String;
  }

  Future<ChatHistory> history(String id, {int? before, int take = 40}) async {
    final response = await _dio.get<ChatJson>(
      '${_thread(id)}/messages',
      queryParameters: {if (before != null) 'before': before, 'take': take},
    );
    return ChatHistory.fromJson(response.data!);
  }

  Future<void> sendText(
    String id,
    String requestId,
    String text, {
    int? replyTo,
  }) async {
    await _dio.post(
      '${_thread(id)}/text',
      data: {'requestId': requestId, 'text': text, 'replyToSequence': replyTo},
    );
  }

  Future<void> sendVoice(
    String id,
    String requestId,
    Uint8List bytes, {
    int? replyTo,
  }) async {
    await _dio.post(
      '${_thread(id)}/voice',
      data: FormData.fromMap({
        'requestId': requestId,
        if (replyTo != null) 'replyToSequence': replyTo.toString(),
        'audio': MultipartFile.fromBytes(
          bytes,
          filename: 'voice.wav',
          contentType: DioMediaType('audio', 'wav'),
        ),
      }),
    );
  }

  Future<Uint8List> voice(String id, int sequence) async {
    final response = await _dio.get<List<int>>(
      '${_thread(id)}/voice/$sequence',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data!);
  }

  Future<void> acknowledge(String id, int through, {required bool read}) async {
    await _dio.put(
      '${_thread(id)}/${read ? 'read' : 'delivered'}',
      data: {'through': through},
    );
  }

  Future<void> decide(String id, int sequence, bool accept) async {
    await _dio.post(
      '${_thread(id)}/decision',
      data: {'requestSequence': sequence, 'accept': accept},
    );
  }

  Future<void> edit(String id, int sequence, String text) async {
    await _dio.put('${_thread(id)}/messages/$sequence', data: {'text': text});
  }

  Future<void> remove(String id, int sequence, {required bool everyone}) async {
    await _dio.delete(
      '${_thread(id)}/messages/$sequence',
      queryParameters: {'everyone': everyone},
    );
  }

  Future<void> clear(String id, int through) async {
    await _dio.put('${_thread(id)}/clear', data: {'through': through});
  }

  Future<void> mute(String id, bool enabled) async {
    await _dio.put('${_thread(id)}/mute', data: {'enabled': enabled});
  }

  Future<void> block(String id, bool enabled) async {
    await _dio.put(
      '/chat/blocks/${Uri.encodeComponent(id)}',
      data: {'enabled': enabled},
    );
  }

  Future<List<ChatJson>> blocks({int skip = 0}) async {
    final response = await _dio.get<List<dynamic>>(
      '/chat/blocks',
      queryParameters: {'skip': skip},
    );
    return response.data!.cast<ChatJson>();
  }

  Future<ChatJson> visibility({bool? enabled}) async {
    final response = enabled == null
        ? await _dio.get<ChatJson>('/chat/invisible')
        : await _dio.put<ChatJson>(
            '/chat/invisible',
            data: {'enabled': enabled},
          );
    return response.data!;
  }

  Future<bool> isOnline(String peerId) async {
    final response = await _dio.post<List<dynamic>>(
      '/chat/presence',
      data: [peerId],
      options: Options(contentType: Headers.jsonContentType),
    );
    return response.data!.cast<ChatJson>().any(
      (peer) => peer['online'] == true,
    );
  }

  Future<ChatJson> credits() async =>
      (await _dio.get<ChatJson>('/chat/credits')).data!;

  Future<List<ChatJson>> packages() async =>
      (await _dio.get<List<dynamic>>('/chat/packages')).data!.cast<ChatJson>();
}
