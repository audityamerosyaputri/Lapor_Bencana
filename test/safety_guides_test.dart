import 'package:flutter_test/flutter_test.dart';
import 'package:lapor_bencana/data/safety_guides.dart';

void main() {
  const bnpbLabel =
      'Diringkas dari Buku Saku BNPB 2012. Belum diverifikasi BPBD.';
  const generalLabel = 'Arahan umum, bukan dari BNPB. Belum diverifikasi.';

  test('Erupsi Gunung Api memakai panduan BNPB halaman cetak 15', () {
    final guide = safetyGuideForHazard('Erupsi Gunung Api');

    expect(guide.title, 'Letusan Gunung Api');
    expect(guide.sections.single.sourceLabel, bnpbLabel);
    expect(
      guide.sections.single.sourceReference,
      'Buku Saku BNPB Edisi 2012, halaman cetak 15.',
    );
    expect(guide.steps, contains('Jangan memakai lensa kontak.'));
    expect(
      guide.steps,
      contains('Pakai masker atau kain penutup hidung dan mulut.'),
    );
    expect(guide.steps, hasLength(4));
  });

  test(
    'Kebakaran kategori aplikasi memisahkan sumber dua kelompok panduan',
    () {
      final guide = safetyGuideForHazard('Kebakaran');

      expect(guide.sections, hasLength(2));
      expect(guide.sections[0].title, 'Kebakaran Hutan dan Lahan');
      expect(guide.sections[0].sourceLabel, bnpbLabel);
      expect(
        guide.sections[0].sourceReference,
        'Buku Saku BNPB Edisi 2012, halaman cetak 36.',
      );
      expect(guide.sections[0].steps, hasLength(3));
      expect(guide.sections[1].title, 'Kebakaran Bangunan');
      expect(guide.sections[1].sourceLabel, generalLabel);
      expect(guide.sections[1].steps, hasLength(3));
      expect(guide.steps, hasLength(6));
    },
  );

  test('kategori kebakaran yang lebih spesifik mendapatkan kelompok tepat', () {
    expect(
      safetyGuideForHazard('Kebakaran Hutan dan Lahan')
          .sections
          .single
          .sourceLabel,
      bnpbLabel,
    );
    expect(
      safetyGuideForHazard('Kebakaran Bangunan').sections.single.sourceLabel,
      generalLabel,
    );
  });

  test('Tanah Longsor memakai arahan umum yang diberikan', () {
    final guide = safetyGuideForHazard('Tanah Longsor');

    expect(guide.sections.single.sourceLabel, generalLabel);
    expect(guide.steps, hasLength(3));
    expect(
      guide.steps.first,
      'Segera menjauh ke samping dari jalur longsoran menuju tempat stabil.',
    );
    expect(
      guide.steps.last,
      contains('jangan menggali di area yang masih bergerak'),
    );
  });

  test('Kekeringan memakai arahan umum yang diberikan', () {
    final guide = safetyGuideForHazard('Kekeringan');

    expect(guide.sections.single.sourceLabel, generalLabel);
    expect(guide.steps, hasLength(3));
    expect(guide.steps.first, 'Utamakan air bersih untuk minum dan memasak.');
  });

  test('Jenis Lain dan kategori tak dikenal memakai panduan fallback', () {
    for (final hazard in [
      'Jenis Lain',
      'Bencana Lainnya',
      'Tsunami',
      'Kategori Asing',
    ]) {
      final guide = safetyGuideForHazard(hazard);
      expect(guide.title, 'Jenis Lain', reason: hazard);
      expect(guide.sections.single.sourceLabel, generalLabel, reason: hazard);
      expect(guide.steps, hasLength(3), reason: hazard);
    }
  });

  test('kategori aplikasi yang telah ada tetap memiliki panduan', () {
    for (final hazard in [
      'Banjir',
      'Gempa Bumi',
      'Tanah Longsor',
      'Kebakaran',
      'Tsunami',
      'Angin Puting Beliung',
      'Erupsi Gunung Api',
      'Bencana Lainnya',
    ]) {
      expect(safetyGuideForHazard(hazard).steps, isNotEmpty, reason: hazard);
    }
  });
}
