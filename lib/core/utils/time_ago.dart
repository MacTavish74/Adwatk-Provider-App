String timeAgo(DateTime dateTime, {String lang = 'ar'}) {
  final now = DateTime.now();
  final diff = now.difference(dateTime);
  final isAr = lang == 'ar';
  if (diff.inSeconds < 60) return isAr ? 'هسه' : 'Just now';
  if (diff.inMinutes < 60) {
    return isAr
        ? 'قبل ${diff.inMinutes} دقيقة'
        : '${diff.inMinutes} min ago';
  }
  if (diff.inHours < 24) {
    return isAr ? 'قبل ${diff.inHours} ساعة' : '${diff.inHours}h ago';
  }
  if (diff.inDays < 7) {
    return isAr ? 'قبل ${diff.inDays} يوم' : '${diff.inDays}d ago';
  }
  return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
}
