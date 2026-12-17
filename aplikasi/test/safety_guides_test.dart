import 'package:flutter_test/flutter_test.dart';
import 'package:lapor_bencana_app/main.dart';

void main() {
  test('panduan empat kategori memakai langkah dan sumber yang ditentukan', () {
    const source = 'Diringkas dari Buku Saku BNPB, edisi 2012.';
    const verification = 'Belum diverifikasi BPBD.';

    final earthquake = safetyGuideForKind('gEmPa BuMi')!;
    expect(earthquake.steps, [
      'Di dalam rumah, masuk ke bawah meja. Jika tidak ada, lindungi kepala dengan bantal.',
      'Jika kompor menyala, segera matikan.',
      'Jangan menggunakan lift.',
      'Di luar rumah, waspadai jatuhan kaca dan papan reklame.',
      'Setelah gempa, jauhi bangunan retak dan waspadai gempa susulan.',
    ]);
    expect(earthquake.source, source);
    expect(earthquake.verificationStatus, verification);

    final tsunami = safetyGuideForKind('TSUNAMI')!;
    expect(tsunami.steps, [
      'Jika di pantai terasa gempa atau air laut surut tiba-tiba, segera lari ke tempat tinggi (bukit atau bangunan tinggi) sambil memberi tahu orang lain.',
      'Jangan segera turun setelah gelombang pertama; gelombang berikutnya biasanya menyusul.',
    ]);
    expect(tsunami.source, source);
    expect(tsunami.verificationStatus, verification);

    final flood = safetyGuideForKind('Banjir')!;
    expect(flood.steps, [
      'Matikan listrik di rumah atau hubungi PLN.',
      'Mengungsi sedini mungkin selagi genangan masih bisa dilewati.',
      'Hindari berjalan dekat saluran air.',
    ]);
    expect(flood.source, source);
    expect(flood.verificationStatus, verification);

    final wind = safetyGuideForKind('ANGIN PUTING BELIUNG')!;
    expect(wind.steps, [
      'Segera masuk ke bangunan kokoh, tutup dan kunci pintu serta jendela.',
      'Matikan listrik dan peralatan elektronik.',
      'Hindari bangunan tinggi, tiang listrik, dan papan reklame.',
    ]);
    expect(wind.source, source);
    expect(wind.verificationStatus, verification);
  });

  test('kategori yang ada memakai panduan dan label sumber kelompok yang sesuai', () {
    final volcano = safetyGuideForKind('Letusan Gunung Api')!;
    expect(volcano.steps, contains('Jangan memakai lensa kontak.'));
    expect(volcano.source, 'Diringkas dari Buku Saku BNPB 2012.');
    expect(volcano.verificationStatus, 'Belum diverifikasi BPBD.');

    final wildfire = safetyGuideForKind('Kebakaran Hutan/Lahan')!;
    expect(
      wildfire.steps,
      contains('Segera laporkan ke Ketua RT atau tokoh masyarakat.'),
    );
    expect(wildfire.source, 'Diringkas dari Buku Saku BNPB 2012.');

    final landslide = safetyGuideForKind('Tanah Longsor')!;
    expect(
      landslide.steps,
      contains('Jangan kembali ke area longsor; waspadai longsor susulan.'),
    );
    expect(landslide.source, 'Arahan umum, bukan dari BNPB.');
    expect(landslide.verificationStatus, 'Belum diverifikasi.');

    final other = safetyGuideForKind('Lainnya')!;
    expect(other.steps, contains('Menjauh dari sumber bahaya.'));
    expect(safetyGuideForKind('Jenis Lain'), same(other));
  });

  test('panduan kebakaran bangunan dan kekeringan tersedia tanpa mengubah kategori', () {
    expect(
      safetyGuideForKind('Kebakaran Bangunan')!.steps,
      contains('Jangan gunakan lift. Hubungi pemadam kebakaran setelah aman.'),
    );
    expect(
      safetyGuideForKind('Kekeringan')!.steps,
      contains('Utamakan air bersih untuk minum dan memasak.'),
    );
  });
}
