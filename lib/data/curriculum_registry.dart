import 'package:material_ui/material_ui.dart';
import '../models/curriculum.dart';
import '../theme/app_theme.dart';

class CurriculumRegistry {
  static const String defaultGradeId = 'sd_5';

  static final List<GradeLevel> grades = [
    const GradeLevel(
      id: 'sd_4',
      name: 'Kelas 4 SD',
      subtitle: 'Bilangan, Pecahan Dasar, Keliling & Luas Bangun Datar',
      topics: [
        MathTopic(
          id: 'sd4_bilangan',
          gradeId: 'sd_4',
          title: 'Bilangan & Operasi Hitung',
          islandName: 'Pulau Permata',
          shortDescription: 'Penjumlahan, pengurangan, perkalian & pembagian',
          primaryColor: AppTheme.emerald,
          accentColor: Color(0xFF047857),
          icon: Icons.calculate_rounded,
          stageCount: 5,
        ),
        MathTopic(
          id: 'sd4_pecahan',
          gradeId: 'sd_4',
          title: 'Pecahan Senilai',
          islandName: 'Pulau Roti',
          shortDescription: 'Mengenal pecahan senilai & membandingkan pecahan',
          primaryColor: AppTheme.coral,
          accentColor: Color(0xFFC2410C),
          icon: Icons.pie_chart_rounded,
          stageCount: 5,
        ),
        MathTopic(
          id: 'sd4_bangun_datar',
          gradeId: 'sd_4',
          title: 'Keliling & Luas',
          islandName: 'Pulau Taman',
          shortDescription: 'Keliling dan luas persegi & persegi panjang',
          primaryColor: AppTheme.sapphire,
          accentColor: Color(0xFF1D4ED8),
          icon: Icons.crop_square_rounded,
          stageCount: 5,
        ),
      ],
    ),
    const GradeLevel(
      id: 'sd_5',
      name: 'Kelas 5 SD',
      subtitle: 'Kurikulum Merdeka • Bilangan, Pecahan, Keliling & Luas, Volume 3D, Kecepatan & Data',
      topics: [
        MathTopic(
          id: 'sd5_bilangan_kpk_fpb',
          gradeId: 'sd_5',
          title: 'Bilangan Cacah, KPK & FPB',
          islandName: 'Pulau Kristal',
          shortDescription: 'Operasi hitung hingga 100.000, KPK & FPB',
          primaryColor: AppTheme.emerald,
          accentColor: Color(0xFF047857),
          icon: Icons.auto_awesome_rounded,
          stageCount: 5,
        ),
        MathTopic(
          id: 'sd5_pecahan_desimal',
          gradeId: 'sd_5',
          title: 'Pecahan & Desimal',
          islandName: 'Pulau Kue Ajaib',
          shortDescription: 'Penjumlahan, pengurangan, perkalian pecahan & desimal',
          primaryColor: AppTheme.coral,
          accentColor: Color(0xFFC2410C),
          icon: Icons.pie_chart_rounded,
          stageCount: 5,
        ),
        MathTopic(
          id: 'sd5_keliling_luas',
          gradeId: 'sd_5',
          title: 'Keliling & Luas Bangun Datar',
          islandName: 'Pulau Taman Geometri',
          shortDescription: 'Persegi panjang, segitiga, jajar genjang & trapesium',
          primaryColor: Color(0xFF14B8A6),
          accentColor: Color(0xFF0F766E),
          icon: Icons.architecture_rounded,
          stageCount: 5,
        ),
        MathTopic(
          id: 'sd5_volume_3d',
          gradeId: 'sd_5',
          title: 'Volume Kubus & Balok 3D',
          islandName: 'Pulau Kubus 3D',
          shortDescription: 'Menghitung volume & rusuk bangun ruang 3D',
          primaryColor: AppTheme.sapphire,
          accentColor: Color(0xFF1D4ED8),
          icon: Icons.view_in_ar_rounded,
          stageCount: 5,
        ),
        MathTopic(
          id: 'sd5_kecepatan_debit',
          gradeId: 'sd_5',
          title: 'Kecepatan, Jarak & Waktu',
          islandName: 'Pulau Balap Angin',
          shortDescription: 'Rumus J = K × W, konversi waktu & debit air',
          primaryColor: AppTheme.amber,
          accentColor: Color(0xFFB45309),
          icon: Icons.speed_rounded,
          stageCount: 5,
        ),
        MathTopic(
          id: 'sd5_skala_data',
          gradeId: 'sd_5',
          title: 'Skala Peta & Data',
          islandName: 'Pulau Peta Bintang',
          shortDescription: 'Skala denah, diagram batang & rata-rata data',
          primaryColor: AppTheme.lavender,
          accentColor: Color(0xFF6D28D9),
          icon: Icons.bar_chart_rounded,
          stageCount: 5,
        ),
      ],
    ),
    const GradeLevel(
      id: 'sd_6',
      name: 'Kelas 6 SD',
      subtitle: 'Bilangan Bulat Negatif, Lingkaran, Persen & Statistika',
      topics: [
        MathTopic(
          id: 'sd6_bilangan_bulat',
          gradeId: 'sd_6',
          title: 'Bilangan Bulat Negatif',
          islandName: 'Pulau Es Kutub',
          shortDescription: 'Operasi hitung bilangan positif & negatif',
          primaryColor: AppTheme.sapphire,
          accentColor: Color(0xFF1D4ED8),
          icon: Icons.ac_unit_rounded,
          stageCount: 5,
        ),
        MathTopic(
          id: 'sd6_persen_rasio',
          gradeId: 'sd_6',
          title: 'Persen & Rasio',
          islandName: 'Pulau Pasar Rempah',
          shortDescription: 'Menghitung diskon, persen & perbandingan rasio',
          primaryColor: AppTheme.coral,
          accentColor: Color(0xFFC2410C),
          icon: Icons.percent_rounded,
          stageCount: 5,
        ),
        MathTopic(
          id: 'sd6_statistika',
          gradeId: 'sd_6',
          title: 'Mean, Median & Modus',
          islandName: 'Pulau Observatorium',
          shortDescription: 'Membaca data diagram & mencari rata-rata',
          primaryColor: AppTheme.lavender,
          accentColor: Color(0xFF6D28D9),
          icon: Icons.insights_rounded,
          stageCount: 5,
        ),
      ],
    ),
  ];

  static GradeLevel getGrade(String gradeId) {
    return grades.firstWhere(
      (g) => g.id == gradeId,
      orElse: () => grades.firstWhere((g) => g.id == defaultGradeId),
    );
  }

  static MathTopic? findTopic(String topicId) {
    for (final grade in grades) {
      for (final topic in grade.topics) {
        if (topic.id == topicId) return topic;
      }
    }
    return null;
  }
}
