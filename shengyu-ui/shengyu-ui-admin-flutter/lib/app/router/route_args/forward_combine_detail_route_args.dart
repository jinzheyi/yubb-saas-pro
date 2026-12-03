class ForwardCombineDetailRouteArgs {
  const ForwardCombineDetailRouteArgs({
    required this.messageId,
    this.depth = 0,
    this.trace = const <String>[],
    this.initialContent,
    this.initialTitle,
    this.currentChatId,
  });

  final String messageId;
  final int depth;
  final List<String> trace;
  final String? initialContent;
  final String? initialTitle;
  final String? currentChatId;
}
