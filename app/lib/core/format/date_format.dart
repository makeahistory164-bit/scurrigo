String formatRunDate(DateTime dateTime) {
  final date = dateTime.toLocal();
  return '${date.year}/${_two(date.month)}/${_two(date.day)}';
}

String formatRunDateTime(DateTime dateTime) {
  final date = dateTime.toLocal();
  return '${formatRunDate(date)} ${_two(date.hour)}:${_two(date.minute)}';
}

String _two(int value) => value.toString().padLeft(2, '0');
