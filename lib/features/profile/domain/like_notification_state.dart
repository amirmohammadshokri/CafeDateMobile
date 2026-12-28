bool hasNewUnreadLikes({
  required int unread,
  required int? previousUnread,
  String? latest,
  String? previousLatest,
}) {
  if (unread <= 0) return false;
  if (previousUnread == null || unread > previousUnread) return true;
  final now = DateTime.tryParse(latest ?? '');
  final old = DateTime.tryParse(previousLatest ?? '');
  return now != null && old != null && now.isAfter(old);
}
