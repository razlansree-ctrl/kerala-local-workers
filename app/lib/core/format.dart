import 'package:intl/intl.dart';

String formatDateTime(DateTime? dt, String languageCode) {
  if (dt == null) return '';
  final local = dt.toLocal();
  return DateFormat('d MMM yyyy, h:mm a').format(local);
}

String timeAgo(DateTime? dt, String languageCode) {
  if (dt == null) return '';
  final diff = DateTime.now().difference(dt.toLocal());
  if (diff.inMinutes < 1) return languageCode == 'ml' ? 'ഇപ്പോൾ' : 'Just now';
  if (diff.inMinutes < 60) {
    return languageCode == 'ml' ? '${diff.inMinutes} മിനിറ്റ് മുമ്പ്' : '${diff.inMinutes} min ago';
  }
  if (diff.inHours < 24) {
    return languageCode == 'ml' ? '${diff.inHours} മണിക്കൂർ മുമ്പ്' : '${diff.inHours} hr ago';
  }
  if (diff.inDays < 7) {
    return languageCode == 'ml' ? '${diff.inDays} ദിവസം മുമ്പ്' : '${diff.inDays} day ago';
  }
  return DateFormat('d MMM yyyy').format(dt.toLocal());
}

String formatDistance(double km, String languageCode) {
  if (km < 1) {
    final m = (km * 1000).round();
    return languageCode == 'ml' ? 'ഏകദേശം $m മീ' : 'About $m m';
  }
  final rounded = km < 10 ? km.toStringAsFixed(1) : km.round().toString();
  return languageCode == 'ml' ? 'ഏകദേശം $rounded കി.മീ' : 'About $rounded km';
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
}