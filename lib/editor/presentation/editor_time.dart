String editorTime(Duration duration, {bool precise = true}) {
  final hours = duration.inHours;
  final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
  final prefix = hours > 0 ? '$hours:' : '';
  final time = '$prefix$minutes:$seconds';
  if (!precise) return time;
  final milliseconds = (duration.inMilliseconds % 1000).toString().padLeft(
    3,
    '0',
  );
  return '$time.$milliseconds';
}
