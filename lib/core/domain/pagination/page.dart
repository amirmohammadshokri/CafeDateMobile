class Page<T> {
  const Page({
    required this.items,
    required this.totalCount,
    required this.skip,
    required this.take,
  });
  final List<T> items;
  final int totalCount;
  final int skip;
  final int take;
  bool get hasNext {
    return skip + items.length < totalCount;
  }
}
