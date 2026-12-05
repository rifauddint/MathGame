enum MathVisualType {
  none,
  fractionBars,
  cuboid3D,
  speedTrack,
  numberLine,
  barChart,
  geometry2D,
}

class MathVisualSpec {
  const MathVisualSpec({
    required this.type,
    this.data = const {},
  });

  final MathVisualType type;

  /// Payload varies by [type]:
  /// - fractionBars: {aNum, aDen, bNum, bDen, op}
  /// - cuboid3D: {length, width, height, unit}
  /// - speedTrack: {distance, speed, time, unknown}
  /// - numberLine: {values: `List<int>`, highlightLabel: String, a: int, b: int}
  /// - barChart: {labels: `List<String>`, values: `List<int>`, title: String}
  /// - geometry2D: {shape: 'rectangle'|'triangle'|'parallelogram'|'trapezoid', labels: Map}
  final Map<String, dynamic> data;
}

class MathQuestion {
  const MathQuestion({
    required this.id,
    required this.topicId,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.hint,
    required this.explanation,
    this.visual = const MathVisualSpec(type: MathVisualType.none),
  });

  final String id;
  final String topicId;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String hint;
  final String explanation;
  final MathVisualSpec visual;

  String get correctAnswer => options[correctIndex];
}
