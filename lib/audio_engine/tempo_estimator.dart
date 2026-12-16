import 'dart:math' as math;

// Con una envolvente de 100 Hz, 30–100 bloques equivalen a 200–60 BPM.
Map<int, double> tempoCorrelations(List<double> envelope, int start, int end) {
  final scores = <int, double>{};
  for (var lag = 30; lag <= 100; lag++) {
    var dot = 0.0, earlier = 0.0, later = 0.0;
    for (var index = start + lag; index < end; index++) {
      final a = envelope[index - lag], b = envelope[index];
      dot += a * b;
      earlier += a * a;
      later += b * b;
    }
    scores[lag] = earlier * later > 0 ? dot / math.sqrt(earlier * later) : 0;
  }
  return scores;
}
