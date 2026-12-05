import 'package:material_ui/material_ui.dart';

enum DifficultyLevel {
  mudah('Mudah', 'Angka lebih sederhana & petunjuk lengkap'),
  sedang('Sedang', 'Sesuai standar kurikulum harian'),
  tantangan('Tantangan', 'Soal cerita & angka lebih menantang');

  const DifficultyLevel(this.label, this.description);
  final String label;
  final String description;
}

class MathTopic {
  const MathTopic({
    required this.id,
    required this.gradeId,
    required this.title,
    required this.islandName,
    required this.shortDescription,
    required this.primaryColor,
    required this.accentColor,
    required this.icon,
    required this.stageCount,
  });

  final String id;
  final String gradeId;
  final String title;
  final String islandName;
  final String shortDescription;
  final Color primaryColor;
  final Color accentColor;
  final IconData icon;
  final int stageCount;
}

class GradeLevel {
  const GradeLevel({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.topics,
  });

  final String id;
  final String name;
  final String subtitle;
  final List<MathTopic> topics;
}
