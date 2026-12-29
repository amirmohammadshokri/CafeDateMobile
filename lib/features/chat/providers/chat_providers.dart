import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/network_providers.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../data/datasources/chat_events.dart';
import '../data/repositories/chat_repository.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(ref.watch(dioProvider)),
);

final chatConnectionProvider = Provider.autoDispose<ChatEvents>((ref) {
  ref.watch(
    authControllerProvider.select((s) => s.asData?.value.user?.publicId),
  );
  final events = ChatEvents(ref.watch(dioProvider));
  ref.onDispose(events.dispose);
  return events;
});

final chatEventsProvider = StreamProvider.autoDispose<ChatEvent>((ref) {
  final events = ref.watch(chatConnectionProvider);
  unawaited(events.start());
  return events.stream;
});
