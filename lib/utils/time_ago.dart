/// Formats a [DateTime] as a short relative string, e.g. "5m ago", "3h ago".
/// Falls back to a plain date once it's more than a week old.
String timeAgo(DateTime? dt, {DateTime? now}) {
  if (dt == null) return '';
  final diff = (now ?? DateTime.now()).difference(dt);

  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
}
