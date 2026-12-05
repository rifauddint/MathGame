import 'dart:math';
import '../models/curriculum.dart';
import '../models/question.dart';

class QuestionGenerator {
  QuestionGenerator({Random? random}) : _rng = random ?? Random();

  final Random _rng;

  List<MathQuestion> generateStage({
    required String topicId,
    required DifficultyLevel difficulty,
    required int count,
  }) {
    final questions = <MathQuestion>[];
    for (var i = 0; i < count; i++) {
      questions.add(_generateOne(topicId, difficulty, i));
    }
    return questions;
  }

  MathQuestion _generateOne(String topicId, DifficultyLevel difficulty, int idx) {
    switch (topicId) {
      // ===== KELAS 5 SD (DEFAULT) =====
      case 'sd5_bilangan_kpk_fpb':
        return _genSd5BilanganKpkFpb(difficulty, idx);
      case 'sd5_pecahan_desimal':
        return _genSd5PecahanDesimal(difficulty, idx);
      case 'sd5_keliling_luas':
        return _genSd5KelilingLuas(difficulty, idx);
      case 'sd5_volume_3d':
        return _genSd5Volume3D(difficulty, idx);
      case 'sd5_kecepatan_debit':
        return _genSd5KecepatanDebit(difficulty, idx);
      case 'sd5_skala_data':
        return _genSd5SkalaData(difficulty, idx);

      // ===== KELAS 4 SD =====
      case 'sd4_bilangan':
        return _genSd4Bilangan(difficulty, idx);
      case 'sd4_pecahan':
        return _genSd4Pecahan(difficulty, idx);
      case 'sd4_bangun_datar':
        return _genSd4BangunDatar(difficulty, idx);

      // ===== KELAS 6 SD =====
      case 'sd6_bilangan_bulat':
        return _genSd6BilanganBulat(difficulty, idx);
      case 'sd6_persen_rasio':
        return _genSd6PersenRasio(difficulty, idx);
      case 'sd6_statistika':
        return _genSd6Statistika(difficulty, idx);

      default:
        return _genSd5BilanganKpkFpb(difficulty, idx);
    }
  }

  // ---------------------------------------------------------------------------
  // KELAS 5 SD: 1. Bilangan Cacah, KPK & FPB
  // ---------------------------------------------------------------------------
  MathQuestion _genSd5BilanganKpkFpb(DifficultyLevel diff, int idx) {
    final mode = idx % 3;
    if (mode == 0) {
      // KPK
      final pairs = diff == DifficultyLevel.mudah
          ? const [
              [4, 6],
              [3, 4],
              [6, 8],
              [5, 6],
              [4, 10],
            ]
          : diff == DifficultyLevel.sedang
              ? const [
                  [6, 9],
                  [8, 12],
                  [10, 15],
                  [12, 18],
                  [9, 12],
                ]
              : const [
                  [12, 16],
                  [15, 20],
                  [14, 21],
                  [18, 24],
                  [16, 24],
                ];
      final pair = pairs[_rng.nextInt(pairs.length)];
      final a = pair[0];
      final b = pair[1];
      final ans = _lcm(a, b);
      final distractors = _intDistractors(ans, [ans ~/ 2, a * b, ans + a, ans + b, _gcd(a, b)]);
      return _buildQuestion(
        id: 'kpk_${a}_${b}_$idx',
        topicId: 'sd5_bilangan_kpk_fpb',
        prompt: 'Lampu dermaga A menyala setiap $a detik dan lampu B setiap $b detik. Setiap berapa detik keduanya menyala bersama? (KPK dari $a dan $b)',
        correct: '$ans detik',
        wrong: distractors.map((v) => '$v detik').toList(),
        hint: 'Cari kelipatan persekutuan terkecil (KPK) dari $a dan $b.',
        explanation: 'Kelipatan $a dan $b bertemu pertama kali di angka $ans.',
        visual: MathVisualSpec(
          type: MathVisualType.numberLine,
          data: {
            'a': a,
            'b': b,
            'highlightLabel': 'KPK($a, $b) = ?',
            'values': [a, a * 2, b, b * 2],
          },
        ),
      );
    } else if (mode == 1) {
      // FPB
      final pairs = diff == DifficultyLevel.mudah
          ? const [
              [8, 12],
              [10, 15],
              [12, 18],
              [6, 15],
            ]
          : const [
              [16, 24],
              [18, 30],
              [24, 36],
              [20, 32],
              [28, 42],
            ];
      final pair = pairs[_rng.nextInt(pairs.length)];
      final a = pair[0];
      final b = pair[1];
      final ans = _gcd(a, b);
      final distractors = _intDistractors(ans, [ans * 2, ans + 2, max(1, ans - 2), a, b]);
      return _buildQuestion(
        id: 'fpb_${a}_${b}_$idx',
        topicId: 'sd5_bilangan_kpk_fpb',
        prompt: 'Ada $a kristal hijau dan $b kristal biru yang akan dimasukkan ke kantong sama banyak. Berapa kantong terbanyak yang bisa dibuat? (FPB dari $a dan $b)',
        correct: '$ans kantong',
        wrong: distractors.map((v) => '$v kantong').toList(),
        hint: 'Cari bilangan terbesar yang bisa membagi habis $a dan $b sekaligus.',
        explanation: 'FPB dari $a dan $b adalah $ans.',
        visual: MathVisualSpec(
          type: MathVisualType.numberLine,
          data: {
            'a': a,
            'b': b,
            'highlightLabel': 'FPB($a, $b) = ?',
            'values': [a, b],
          },
        ),
      );
    } else {
      // Operasi Hitung Bilangan Cacah (sampai puluhan ribu)
      final mult = diff == DifficultyLevel.mudah ? 100 : (diff == DifficultyLevel.sedang ? 500 : 1250);
      final a = (_rng.nextInt(9) + 4) * mult;
      final b = (_rng.nextInt(6) + 2) * mult;
      final isAdd = _rng.nextBool();
      final ans = isAdd ? a + b : a - b;
      final op = isAdd ? '+' : '−';
      final distractors = _intDistractors(ans, [ans + mult, max(100, ans - mult), ans + 100, ans + 200]);
      return _buildQuestion(
        id: 'cacah_${a}_${b}_$idx',
        topicId: 'sd5_bilangan_kpk_fpb',
        prompt: 'Harta pulau terkumpul sebanyak ${_fmt(a)} koin, lalu ${isAdd ? "ditambah" : "digunakan"} ${_fmt(b)} koin. Berapa hasil dari ${_fmt(a)} $op ${_fmt(b)}?',
        correct: _fmt(ans),
        wrong: distractors.map(_fmt).toList(),
        hint: 'Hitung dari nilai tempat ratusan dan ribuan secara sejajar.',
        explanation: '${_fmt(a)} $op ${_fmt(b)} = ${_fmt(ans)}.',
        visual: MathVisualSpec(
          type: MathVisualType.numberLine,
          data: {
            'a': a,
            'b': b,
            'highlightLabel': '${_fmt(a)} $op ${_fmt(b)} = ?',
            'values': [a, b],
          },
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // KELAS 5 SD: 2. Pecahan & Desimal
  // ---------------------------------------------------------------------------
  MathQuestion _genSd5PecahanDesimal(DifficultyLevel diff, int idx) {
    final mode = idx % 3;
    if (mode == 0) {
      // Penjumlahan pecahan berpenyebut berbeda / sama
      final denOptions = diff == DifficultyLevel.mudah
          ? const [
              [4, 4],
              [6, 6],
              [8, 8],
              [5, 5],
            ]
          : const [
              [2, 4],
              [3, 6],
              [4, 8],
              [2, 6],
              [3, 9],
            ];
      final dens = denOptions[_rng.nextInt(denOptions.length)];
      final d1 = dens[0];
      final d2 = dens[1];
      final n1 = _rng.nextInt(d1 - 1) + 1;
      final n2 = _rng.nextInt(d2 - 1) + 1;

      final commonDen = _lcm(d1, d2);
      final sumNum = n1 * (commonDen ~/ d1) + n2 * (commonDen ~/ d2);
      final g = _gcd(sumNum, commonDen);
      final simpNum = sumNum ~/ g;
      final simpDen = commonDen ~/ g;
      final ansStr = simpDen == 1 ? '$simpNum' : '$simpNum/$simpDen';

      final wrongs = <String>{};
      final candidates = [
        '${n1 + n2}/${d1 + d2}',
        '${sumNum + 1}/$commonDen',
        '${max(1, sumNum - 1)}/$commonDen',
        '${simpNum + 1}/${simpDen == 1 ? 2 : simpDen}',
      ];
      for (final c in candidates) {
        if (c != ansStr && wrongs.length < 3) wrongs.add(c);
      }
      while (wrongs.length < 3) {
        wrongs.add('${simpNum + wrongs.length + 2}/${max(2, simpDen)}');
      }

      return _buildQuestion(
        id: 'pecahan_add_${n1}_${d1}_${n2}_${d2}_$idx',
        topicId: 'sd5_pecahan_desimal',
        prompt: 'Koki pulau menggabungkan $n1/$d1 loyang kue dan $n2/$d2 loyang kue. Berapa total bagian kue sekarang?',
        correct: ansStr,
        wrong: wrongs.toList(),
        hint: 'Samakan penyebutnya terlebih dahulu ke $commonDen, lalu jumlahkan pembilangnya.',
        explanation: '$n1/$d1 + $n2/$d2 = ${n1 * (commonDen ~/ d1)}/$commonDen + ${n2 * (commonDen ~/ d2)}/$commonDen = $sumNum/$commonDen${g > 1 ? " = $ansStr" : ""}.',
        visual: MathVisualSpec(
          type: MathVisualType.fractionBars,
          data: {
            'aNum': n1,
            'aDen': d1,
            'bNum': n2,
            'bDen': d2,
            'op': '+',
          },
        ),
      );
    } else if (mode == 1) {
      // Pengurangan pecahan
      final d = diff == DifficultyLevel.mudah ? 6 : 8;
      final n1 = _rng.nextInt(d - 2) + 3; // at least 3
      final n2 = _rng.nextInt(n1 - 1) + 1;
      final diffNum = n1 - n2;
      final g = _gcd(diffNum, d);
      final simpNum = diffNum ~/ g;
      final simpDen = d ~/ g;
      final ansStr = '$simpNum/$simpDen';

      final wrongs = <String>{};
      for (final c in [
        '${diffNum + 1}/$d',
        '${max(1, diffNum - 1)}/$d',
        '${n1 + n2}/$d',
        '${simpNum + 1}/${simpDen + 1}',
      ]) {
        if (c != ansStr && wrongs.length < 3) wrongs.add(c);
      }

      return _buildQuestion(
        id: 'pecahan_sub_${n1}_${n2}_${d}_$idx',
        topicId: 'sd5_pecahan_desimal',
        prompt: 'Ada $n1/$d batang cokelat di meja, lalu dimakan $n2/$d bagian. Berapa sisa cokelatnya?',
        correct: ansStr,
        wrong: wrongs.toList(),
        hint: 'Karena penyebutnya sama ($d), cukup kurangkan pembilangnya: $n1 − $n2.',
        explanation: '$n1/$d − $n2/$d = $diffNum/$d${g > 1 ? " = $ansStr" : ""}.',
        visual: MathVisualSpec(
          type: MathVisualType.fractionBars,
          data: {
            'aNum': n1,
            'aDen': d,
            'bNum': n2,
            'bDen': d,
            'op': '−',
          },
        ),
      );
    } else {
      // Desimal
      final aTenths = _rng.nextInt(25) + 12; // 1.2 - 3.6
      final bTenths = _rng.nextInt(15) + 5; // 0.5 - 1.9
      final isAdd = diff != DifficultyLevel.tantangan || _rng.nextBool();
      final resTenths = isAdd ? aTenths + bTenths : aTenths - bTenths;
      String fmtDec(int t) => (t / 10).toStringAsFixed(1).replaceAll('.', ',');
      final ansStr = fmtDec(resTenths);
      final wrongs = [
        fmtDec(resTenths + 2),
        fmtDec(max(1, resTenths - 3)),
        fmtDec(resTenths + 10),
      ];
      return _buildQuestion(
        id: 'desimal_${aTenths}_${bTenths}_$idx',
        topicId: 'sd5_pecahan_desimal',
        prompt: 'Hitung hasil bilangan desimal berikut: ${fmtDec(aTenths)} ${isAdd ? "+" : "−"} ${fmtDec(bTenths)} = ...',
        correct: ansStr,
        wrong: wrongs,
        hint: 'Sejajarkan tanda koma (,) saat menjumlahkan atau mengurangkan bilangan desimal.',
        explanation: '${fmtDec(aTenths)} ${isAdd ? "+" : "−"} ${fmtDec(bTenths)} = $ansStr.',
        visual: MathVisualSpec(
          type: MathVisualType.fractionBars,
          data: {
            'aNum': aTenths % 10 == 0 ? 5 : aTenths % 10,
            'aDen': 10,
            'bNum': bTenths % 10 == 0 ? 5 : bTenths % 10,
            'bDen': 10,
            'op': isAdd ? '+' : '−',
          },
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // KELAS 5 SD: 3. Keliling & Luas Bangun Datar (Kurikulum Merdeka)
  // ---------------------------------------------------------------------------
  MathQuestion _genSd5KelilingLuas(DifficultyLevel diff, int idx) {
    final mode = idx % 4;
    if (mode == 0) {
      // Luas Segitiga (alas * tinggi / 2)
      final alas = (_rng.nextInt(diff == DifficultyLevel.mudah ? 5 : 8) + 3) * 2; // even
      final tinggi = _rng.nextInt(diff == DifficultyLevel.mudah ? 5 : 8) + 4;
      final ans = (alas * tinggi) ~/ 2;
      final distractors = _intDistractors(ans, [alas * tinggi, alas + tinggi, ans + alas, max(4, ans - tinggi)]);
      return _buildQuestion(
        id: 'sd5_segitiga_${alas}_${tinggi}_$idx',
        topicId: 'sd5_keliling_luas',
        prompt: 'Layar perahu berbentuk segitiga memiliki alas $alas cm dan tinggi $tinggi cm. Berapa luas segitiga tersebut?',
        correct: '$ans cm²',
        wrong: distractors.map((v) => '$v cm²').toList(),
        hint: 'Luas segitiga = (alas × tinggi) ÷ 2 = ($alas × $tinggi) ÷ 2.',
        explanation: 'L = ($alas × $tinggi) ÷ 2 = ${alas * tinggi} ÷ 2 = $ans cm².',
        visual: MathVisualSpec(
          type: MathVisualType.geometry2D,
          data: {
            'shape': 'triangle',
            'base': '$alas cm',
            'height': '$tinggi cm',
          },
        ),
      );
    } else if (mode == 1) {
      // Keliling & Luas Persegi Panjang
      final p = _rng.nextInt(diff == DifficultyLevel.mudah ? 7 : 12) + 6;
      final l = _rng.nextInt(diff == DifficultyLevel.mudah ? 5 : 8) + 3;
      final askPerimeter = idx % 2 == 1;
      final ans = askPerimeter ? 2 * (p + l) : p * l;
      final unit = askPerimeter ? 'm' : 'm²';
      final distractors = _intDistractors(ans, [p * l, 2 * (p + l), p + l, ans + 4]);
      return _buildQuestion(
        id: 'sd5_pp_${p}_${l}_$idx',
        topicId: 'sd5_keliling_luas',
        prompt: 'Taman pulau berbentuk persegi panjang memiliki panjang $p m dan lebar $l m. Berapa ${askPerimeter ? "keliling pagar taman" : "luas taman"} tersebut?',
        correct: '$ans $unit',
        wrong: distractors.map((v) => '$v $unit').toList(),
        hint: askPerimeter
            ? 'Keliling persegi panjang = 2 × (panjang + lebar) = 2 × ($p + $l).'
            : 'Luas persegi panjang = panjang × lebar = $p × $l.',
        explanation: askPerimeter
            ? 'K = 2 × ($p + $l) = 2 × ${p + l} = $ans m.'
            : 'L = $p × $l = $ans m².',
        visual: MathVisualSpec(
          type: MathVisualType.geometry2D,
          data: {
            'shape': 'rectangle',
            'base': '$p m',
            'height': '$l m',
          },
        ),
      );
    } else if (mode == 2) {
      // Luas Jajar Genjang (alas * tinggi)
      final alas = _rng.nextInt(diff == DifficultyLevel.mudah ? 6 : 10) + 5;
      final tinggi = _rng.nextInt(diff == DifficultyLevel.mudah ? 5 : 8) + 4;
      final ans = alas * tinggi;
      final distractors = _intDistractors(ans, [(alas * tinggi) ~/ 2, 2 * (alas + tinggi), ans + alas, max(6, ans - tinggi)]);
      return _buildQuestion(
        id: 'sd5_jg_${alas}_${tinggi}_$idx',
        topicId: 'sd5_keliling_luas',
        prompt: 'Atap pos pulau berbentuk jajar genjang dengan alas $alas cm dan tinggi $tinggi cm. Berapa luasnya?',
        correct: '$ans cm²',
        wrong: distractors.map((v) => '$v cm²').toList(),
        hint: 'Luas jajar genjang = alas × tinggi ($alas × $tinggi).',
        explanation: 'L = $alas × $tinggi = $ans cm².',
        visual: MathVisualSpec(
          type: MathVisualType.geometry2D,
          data: {
            'shape': 'parallelogram',
            'base': '$alas cm',
            'height': '$tinggi cm',
          },
        ),
      );
    } else {
      // Luas Trapesium ((a + b) * t / 2)
      final top = _rng.nextInt(5) + 4;
      final bottom = top + (_rng.nextInt(4) + 2) * 2; // ensures top+bottom even if top even
      final tinggi = (_rng.nextInt(4) + 2) * 2; // always even so integer area
      final ans = ((top + bottom) * tinggi) ~/ 2;
      final distractors = _intDistractors(ans, [(top + bottom) * tinggi, bottom * tinggi, ans + tinggi, max(6, ans - top)]);
      return _buildQuestion(
        id: 'sd5_trap_${top}_${bottom}_${tinggi}_$idx',
        topicId: 'sd5_keliling_luas',
        prompt: 'Panggung pulau berbentuk trapesium dengan sisi sejajar $top cm dan $bottom cm, serta tinggi $tinggi cm. Berapa luasnya?',
        correct: '$ans cm²',
        wrong: distractors.map((v) => '$v cm²').toList(),
        hint: 'Luas trapesium = ((sisi atas + sisi bawah) × tinggi) ÷ 2.',
        explanation: 'L = (($top + $bottom) × $tinggi) ÷ 2 = (${top + bottom} × $tinggi) ÷ 2 = $ans cm².',
        visual: MathVisualSpec(
          type: MathVisualType.geometry2D,
          data: {
            'shape': 'trapezoid',
            'top': '$top cm',
            'base': '$bottom cm',
            'height': '$tinggi cm',
          },
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // KELAS 5 SD: 4. Volume Kubus & Balok 3D
  // ---------------------------------------------------------------------------
  MathQuestion _genSd5Volume3D(DifficultyLevel diff, int idx) {
    final isCube = idx % 2 == 0;
    if (isCube) {
      final maxSide = diff == DifficultyLevel.mudah ? 4 : (diff == DifficultyLevel.sedang ? 6 : 8);
      final s = _rng.nextInt(maxSide - 1) + 2; // 2..maxSide
      final vol = s * s * s;
      final distractors = _intDistractors(vol, [s * s * 6, s * 3, s * s, vol + s * s, max(4, vol - s)]);
      return _buildQuestion(
        id: 'kubus_${s}_$idx',
        topicId: 'sd5_volume_3d',
        prompt: 'Lihat tumpukan kubus 3D ini! Panjang setiap rusuknya $s cm. Berapa volume kubus tersebut?',
        correct: '$vol cm³',
        wrong: distractors.map((v) => '$v cm³').toList(),
        hint: 'Volume kubus = rusuk × rusuk × rusuk ($s × $s × $s).',
        explanation: 'V = $s × $s × $s = $vol cm³.',
        visual: MathVisualSpec(
          type: MathVisualType.cuboid3D,
          data: {
            'length': s,
            'width': s,
            'height': s,
            'unit': 'cm',
          },
        ),
      );
    } else {
      final maxDim = diff == DifficultyLevel.mudah ? 4 : (diff == DifficultyLevel.sedang ? 6 : 8);
      final p = _rng.nextInt(maxDim - 1) + 3;
      final l = _rng.nextInt(min(4, maxDim - 1)) + 2;
      final t = _rng.nextInt(min(4, maxDim - 1)) + 2;
      final vol = p * l * t;
      final distractors = _intDistractors(vol, [p + l + t, p * l, vol + p, max(6, vol - l * t)]);
      return _buildQuestion(
        id: 'balok_${p}_${l}_${t}_$idx',
        topicId: 'sd5_volume_3d',
        prompt: 'Peti harta 3D berbentuk balok memiliki panjang $p cm, lebar $l cm, dan tinggi $t cm. Berapa volumenya?',
        correct: '$vol cm³',
        wrong: distractors.map((v) => '$v cm³').toList(),
        hint: 'Volume balok = panjang × lebar × tinggi ($p × $l × $t).',
        explanation: 'V = $p × $l × $t = $vol cm³.',
        visual: MathVisualSpec(
          type: MathVisualType.cuboid3D,
          data: {
            'length': p,
            'width': l,
            'height': t,
            'unit': 'cm',
          },
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // KELAS 5 SD: 4. Kecepatan, Jarak, Waktu & Debit
  // ---------------------------------------------------------------------------
  MathQuestion _genSd5KecepatanDebit(DifficultyLevel diff, int idx) {
    final mode = idx % 3;
    final speeds = diff == DifficultyLevel.mudah ? [20, 30, 40, 50] : [40, 50, 60, 70, 80];
    final times = diff == DifficultyLevel.mudah ? [2, 3, 4] : [2, 3, 4, 5];
    final speed = speeds[_rng.nextInt(speeds.length)];
    final time = times[_rng.nextInt(times.length)];
    final dist = speed * time;

    if (mode == 0) {
      // Cari Jarak
      final distractors = _intDistractors(dist, [dist + speed, max(10, dist - speed), speed + time]);
      return _buildQuestion(
        id: 'jarak_${speed}_${time}_$idx',
        topicId: 'sd5_kecepatan_debit',
        prompt: 'Kapal angin melaju dengan kecepatan $speed km/jam selama $time jam. Berapa jarak yang ditempuh?',
        correct: '$dist km',
        wrong: distractors.map((v) => '$v km').toList(),
        hint: 'Gunakan rumus segitiga J-K-W: Jarak = Kecepatan × Waktu.',
        explanation: 'Jarak = $speed km/jam × $time jam = $dist km.',
        visual: MathVisualSpec(
          type: MathVisualType.speedTrack,
          data: {
            'speed': '$speed km/jam',
            'time': '$time jam',
            'distance': '? km',
          },
        ),
      );
    } else if (mode == 1) {
      // Cari Kecepatan
      final distractors = _intDistractors(speed, [speed + 10, max(10, speed - 10), dist ~/ 2]);
      return _buildQuestion(
        id: 'kecepatan_${dist}_${time}_$idx',
        topicId: 'sd5_kecepatan_debit',
        prompt: 'Perahu pulau menempuh jarak $dist km dalam waktu $time jam. Berapa kecepatan rata-ratanya?',
        correct: '$speed km/jam',
        wrong: distractors.map((v) => '$v km/jam').toList(),
        hint: 'Kecepatan = Jarak ÷ Waktu ($dist ÷ $time).',
        explanation: 'Kecepatan = $dist ÷ $time = $speed km/jam.',
        visual: MathVisualSpec(
          type: MathVisualType.speedTrack,
          data: {
            'speed': '? km/jam',
            'time': '$time jam',
            'distance': '$dist km',
          },
        ),
      );
    } else {
      // Cari Waktu
      final distractors = _intDistractors(time, [time + 1, time + 2, max(1, time - 1), time + 3]);
      return _buildQuestion(
        id: 'waktu_${dist}_${speed}_$idx',
        topicId: 'sd5_kecepatan_debit',
        prompt: 'Jarak antar dua pulau adalah $dist km. Jika kapal berlayar $speed km/jam, berapa lama perjalanannya?',
        correct: '$time jam',
        wrong: distractors.map((v) => '$v jam').toList(),
        hint: 'Waktu = Jarak ÷ Kecepatan ($dist ÷ $speed).',
        explanation: 'Waktu = $dist ÷ $speed = $time jam.',
        visual: MathVisualSpec(
          type: MathVisualType.speedTrack,
          data: {
            'speed': '$speed km/jam',
            'time': '? jam',
            'distance': '$dist km',
          },
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // KELAS 5 SD: 5. Skala Peta & Pengolahan Data
  // ---------------------------------------------------------------------------
  MathQuestion _genSd5SkalaData(DifficultyLevel diff, int idx) {
    if (idx % 2 == 0) {
      // Diagram Batang / Rata-rata
      final base = diff == DifficultyLevel.mudah ? 4 : 6;
      final v1 = (_rng.nextInt(4) + 2) * 2;
      final v2 = (_rng.nextInt(4) + 3) * 2;
      final v3 = (_rng.nextInt(4) + 2) * 2;
      // Ensure sum is divisible by 4 for clean integer mean
      final partial = v1 + v2 + v3;
      final remainder = partial % 4;
      final v4 = base + (remainder == 0 ? 4 : (4 - remainder));
      final total = v1 + v2 + v3 + v4;
      final mean = total ~/ 4;
      final askTotal = diff == DifficultyLevel.mudah && _rng.nextBool();

      if (askTotal) {
        final distractors = _intDistractors(total, [total + 4, max(4, total - 4), total + 2]);
        return _buildQuestion(
          id: 'data_sum_${total}_$idx',
          topicId: 'sd5_skala_data',
          prompt: 'Diagram menunjukkan jumlah bintang yang dikumpulkan 4 hari. Berapa total seluruh bintangnya?',
          correct: '$total bintang',
          wrong: distractors.map((v) => '$v bintang').toList(),
          hint: 'Jumlahkan tinggi semua batang pada diagram: $v1 + $v2 + $v3 + $v4.',
          explanation: '$v1 + $v2 + $v3 + $v4 = $total bintang.',
          visual: MathVisualSpec(
            type: MathVisualType.barChart,
            data: {
              'title': 'Bintang Harian',
              'labels': ['Sen', 'Sel', 'Rab', 'Kam'],
              'values': [v1, v2, v3, v4],
            },
          ),
        );
      } else {
        final distractors = _intDistractors(mean, [mean + 2, max(1, mean - 2), mean + 1, total]);
        return _buildQuestion(
          id: 'data_mean_${mean}_$idx',
          topicId: 'sd5_skala_data',
          prompt: 'Perhatikan diagram panen buah di pulau selama 4 hari. Berapa rata-rata panen per hari?',
          correct: '$mean buah',
          wrong: distractors.map((v) => '$v buah').toList(),
          hint: 'Rata-rata = (Jumlah seluruh data) ÷ 4 hari = $total ÷ 4.',
          explanation: 'Total = $v1 + $v2 + $v3 + $v4 = $total. Rata-rata = $total ÷ 4 = $mean buah.',
          visual: MathVisualSpec(
            type: MathVisualType.barChart,
            data: {
              'title': 'Panen Buah Pulau',
              'labels': ['Sen', 'Sel', 'Rab', 'Kam'],
              'values': [v1, v2, v3, v4],
            },
          ),
        );
      }
    } else {
      // Skala Peta
      final scales = diff == DifficultyLevel.mudah ? [100, 200, 500] : [200, 500, 1000];
      final scaleFactor = scales[_rng.nextInt(scales.length)]; // 1 : scaleFactor (cm)
      final mapCm = _rng.nextInt(5) + 3; // 3..7 cm
      final realMeters = (mapCm * scaleFactor) ~/ 100;
      final distractors = _intDistractors(realMeters, [realMeters * 10, realMeters + 5, max(2, realMeters - 4)]);
      return _buildQuestion(
        id: 'skala_${scaleFactor}_${mapCm}_$idx',
        topicId: 'sd5_skala_data',
        prompt: 'Peta pulau memiliki skala 1 : $scaleFactor. Jika jarak mercusuar di peta $mapCm cm, berapa jarak sebenarnya (dalam meter)?',
        correct: '$realMeters meter',
        wrong: distractors.map((v) => '$v meter').toList(),
        hint: 'Jarak sebenarnya = $mapCm cm × $scaleFactor = ${mapCm * scaleFactor} cm. Ingat 100 cm = 1 meter!',
        explanation: '$mapCm × $scaleFactor = ${mapCm * scaleFactor} cm = $realMeters meter.',
        visual: MathVisualSpec(
          type: MathVisualType.speedTrack,
          data: {
            'speed': 'Skala 1:$scaleFactor',
            'time': 'Peta $mapCm cm',
            'distance': '? meter',
          },
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // KELAS 4 SD (Configurable Grade Support)
  // ---------------------------------------------------------------------------
  MathQuestion _genSd4Bilangan(DifficultyLevel diff, int idx) {
    final a = _rng.nextInt(diff == DifficultyLevel.mudah ? 8 : 15) + 4;
    final b = _rng.nextInt(diff == DifficultyLevel.mudah ? 7 : 12) + 3;
    final ans = a * b;
    final distractors = _intDistractors(ans, [ans + a, max(2, ans - b), a + b]);
    return _buildQuestion(
      id: 'sd4_mul_${a}_${b}_$idx',
      topicId: 'sd4_bilangan',
      prompt: 'Ada $a keranjang buah dan setiap keranjang berisi $b apel. Berapa jumlah seluruh apel? ($a × $b)',
      correct: '$ans apel',
      wrong: distractors.map((v) => '$v apel').toList(),
      hint: 'Kalikan jumlah keranjang ($a) dengan isi per keranjang ($b).',
      explanation: '$a × $b = $ans apel.',
    );
  }

  MathQuestion _genSd4Pecahan(DifficultyLevel diff, int idx) {
    final baseNum = _rng.nextInt(3) + 1;
    final baseDen = baseNum + _rng.nextInt(3) + 1;
    final mult = _rng.nextInt(3) + 2;
    final ans = '${baseNum * mult}/${baseDen * mult}';
    return _buildQuestion(
      id: 'sd4_pec_${baseNum}_${baseDen}_$idx',
      topicId: 'sd4_pecahan',
      prompt: 'Manakah pecahan yang senilai dengan $baseNum/$baseDen?',
      correct: ans,
      wrong: [
        '${baseNum * mult + 1}/${baseDen * mult}',
        '${baseNum + mult}/${baseDen + mult}',
        '${baseNum * mult}/${baseDen * mult + 2}',
      ],
      hint: 'Kalikan pembilang dan penyebut dengan angka yang sama (misalnya × $mult).',
      explanation: '$baseNum × $mult = ${baseNum * mult} dan $baseDen × $mult = ${baseDen * mult}, jadi $ans.',
      visual: MathVisualSpec(
        type: MathVisualType.fractionBars,
        data: {
          'aNum': baseNum,
          'aDen': baseDen,
          'bNum': baseNum * mult,
          'bDen': baseDen * mult,
          'op': '=',
        },
      ),
    );
  }

  MathQuestion _genSd4BangunDatar(DifficultyLevel diff, int idx) {
    final p = _rng.nextInt(8) + 4;
    final l = _rng.nextInt(6) + 3;
    final isArea = idx % 2 == 0;
    final ans = isArea ? p * l : 2 * (p + l);
    final unit = isArea ? 'cm²' : 'cm';
    final distractors = _intDistractors(ans, [p + l, p * l, 2 * (p + l), ans + 4]);
    return _buildQuestion(
      id: 'sd4_bd_${p}_${l}_$idx',
      topicId: 'sd4_bangun_datar',
      prompt: 'Taman persegi panjang berukuran panjang $p cm dan lebar $l cm. Berapa ${isArea ? "luas" : "keliling"} taman itu?',
      correct: '$ans $unit',
      wrong: distractors.map((v) => '$v $unit').toList(),
      hint: isArea ? 'Luas = panjang × lebar.' : 'Keliling = 2 × (panjang + lebar).',
      explanation: isArea ? '$p × $l = $ans cm².' : '2 × ($p + $l) = $ans cm.',
    );
  }

  // ---------------------------------------------------------------------------
  // KELAS 6 SD (Configurable Grade Support)
  // ---------------------------------------------------------------------------
  MathQuestion _genSd6BilanganBulat(DifficultyLevel diff, int idx) {
    final a = _rng.nextInt(15) + 5;
    final b = _rng.nextInt(20) + 10;
    final ans = a - b;
    final distractors = _intDistractors(ans, [b - a, ans - 2, ans + 3, -(a + b)]);
    return _buildQuestion(
      id: 'sd6_neg_${a}_${b}_$idx',
      topicId: 'sd6_bilangan_bulat',
      prompt: 'Suhu di Pulau Es awalnya $a°C, lalu turun $b°C. Berapa suhu sekarang? ($a − $b)',
      correct: '$ans°C',
      wrong: distractors.map((v) => '$v°C').toList(),
      hint: 'Karena $b lebih besar dari $a, hasilnya adalah bilangan negatif.',
      explanation: '$a − $b = $ans°C.',
    );
  }

  MathQuestion _genSd6PersenRasio(DifficultyLevel diff, int idx) {
    final percents = [10, 20, 25, 50];
    final p = percents[_rng.nextInt(percents.length)];
    final price = (_rng.nextInt(8) + 2) * 20; // 40..180
    final ans = (price * p) ~/ 100;
    final distractors = _intDistractors(ans, [ans + 5, max(2, ans - 5), price - ans]);
    return _buildQuestion(
      id: 'sd6_pct_${p}_${price}_$idx',
      topicId: 'sd6_persen_rasio',
      prompt: 'Berapakah $p% dari $price koin emas?',
      correct: '$ans koin',
      wrong: distractors.map((v) => '$v koin').toList(),
      hint: '$p% artinya $p/100 × $price.',
      explanation: '($p ÷ 100) × $price = $ans koin.',
    );
  }

  MathQuestion _genSd6Statistika(DifficultyLevel diff, int idx) {
    final v1 = (_rng.nextInt(4) + 5) * 2;
    final v2 = v1 + 2;
    final v3 = v1 + 4;
    final v4 = v1 + 6;
    final mean = (v1 + v2 + v3 + v4) ~/ 4;
    final distractors = _intDistractors(mean, [mean + 2, mean - 2, v4]);
    return _buildQuestion(
      id: 'sd6_stat_${mean}_$idx',
      topicId: 'sd6_statistika',
      prompt: 'Tentukan rata-rata (mean) dari data pengamatan bintang pada diagram berikut!',
      correct: '$mean',
      wrong: distractors.map((e) => '$e').toList(),
      hint: 'Jumlahkan seluruh nilai lalu bagi dengan 4.',
      explanation: '($v1 + $v2 + $v3 + $v4) ÷ 4 = $mean.',
      visual: MathVisualSpec(
        type: MathVisualType.barChart,
        data: {
          'title': 'Data Bintang',
          'labels': ['A', 'B', 'C', 'D'],
          'values': [v1, v2, v3, v4],
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  MathQuestion _buildQuestion({
    required String id,
    required String topicId,
    required String prompt,
    required String correct,
    required List<String> wrong,
    required String hint,
    required String explanation,
    MathVisualSpec visual = const MathVisualSpec(type: MathVisualType.none),
  }) {
    final uniqueWrong = wrong.where((w) => w != correct).toSet().take(3).toList();
    while (uniqueWrong.length < 3) {
      uniqueWrong.add('${uniqueWrong.length + 11}');
    }
    final all = [correct, ...uniqueWrong]..shuffle(_rng);
    return MathQuestion(
      id: id,
      topicId: topicId,
      prompt: prompt,
      options: all,
      correctIndex: all.indexOf(correct),
      hint: hint,
      explanation: explanation,
      visual: visual,
    );
  }

  List<int> _intDistractors(int answer, List<int> candidates) {
    final out = <int>[];
    for (final c in candidates) {
      if (c != answer && !out.contains(c)) {
        out.add(c);
      }
      if (out.length == 3) break;
    }
    var step = 1;
    while (out.length < 3) {
      final candidate = answer + step * 3;
      if (candidate != answer && !out.contains(candidate)) {
        out.add(candidate);
      }
      step++;
    }
    return out;
  }

  int _gcd(int a, int b) {
    a = a.abs();
    b = b.abs();
    while (b != 0) {
      final t = b;
      b = a % b;
      a = t;
    }
    return a == 0 ? 1 : a;
  }

  int _lcm(int a, int b) => (a * b) ~/ _gcd(a, b);

  String _fmt(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final idxFromEnd = s.length - i;
      buf.write(s[i]);
      if (idxFromEnd > 1 && idxFromEnd % 3 == 1) {
        buf.write('.');
      }
    }
    return buf.toString();
  }
}
