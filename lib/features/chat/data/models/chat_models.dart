typedef ChatJson = Map<String, dynamic>;

class ChatThread {
  const ChatThread({
    required this.id,
    required this.peerId,
    required this.name,
    required this.state,
    required this.incomingRequest,
    required this.muted,
    required this.restricted,
    required this.lastSequence,
    required this.readThrough,
    required this.peerReadThrough,
    required this.peerDeliveredThrough,
    required this.unread,
  });

  factory ChatThread.fromJson(ChatJson json) => ChatThread(
    id: json['conversationId'] as String,
    peerId: json['peerId'] as String?,
    name: json['firstName'] as String?,
    state: json['state'] as String,
    incomingRequest: json['incomingRequest'] as bool,
    muted: json['isMuted'] as bool,
    restricted: json['restricted'] as bool,
    lastSequence: json['lastSequence'] as int,
    readThrough: json['readThrough'] as int,
    peerReadThrough: json['peerReadThrough'] as int,
    peerDeliveredThrough: json['peerDeliveredThrough'] as int,
    unread: json['unread'] as int,
  );

  final String id;
  final String? peerId;
  final String? name;
  final String state;
  final bool incomingRequest;
  final bool muted;
  final bool restricted;
  final int lastSequence;
  final int readThrough;
  final int peerReadThrough;
  final int peerDeliveredThrough;
  final int unread;

  bool get canSend => state == 'Active' && !restricted;
  String get title => name ?? 'گفتگو';
}

class ChatMessage {
  ChatMessage.fromJson(ChatJson json)
    : sequence = json['sequence'] as int,
      mine = json['mine'] as bool,
      kind = json['kind'] as String,
      text = json['text'] as String?,
      replyPreview = json['replyPreview'] as String?,
      deleted = json['deleted'] as bool,
      edited = json['editedAt'] != null;

  final int sequence;
  final bool mine;
  final String kind;
  final String? text;
  final String? replyPreview;
  final bool deleted;
  final bool edited;

  bool get isVoice => kind == 'Voice';
  bool get isSystem => kind == 'System';
  String get label => deleted
      ? 'پیام حذف شده است'
      : isVoice
      ? 'پیام صوتی'
      : (text ?? '');
}

class ChatHistory {
  ChatHistory.fromJson(ChatJson json)
    : thread = ChatThread.fromJson(json['thread'] as ChatJson),
      messages = (json['messages'] as List)
          .cast<ChatJson>()
          .map(ChatMessage.fromJson)
          .toList(),
      hasMore = json['hasMore'] as bool;

  final ChatThread thread;
  final List<ChatMessage> messages;
  final bool hasMore;
}

class ChatPeer {
  const ChatPeer({required this.id, required this.name});

  factory ChatPeer.fromJson(ChatJson json) => ChatPeer(
    id: json['publicId'] as String,
    name: (json['nickName'] ?? json['firstName'] ?? 'کاربر') as String,
  );

  final String id;
  final String name;
}
