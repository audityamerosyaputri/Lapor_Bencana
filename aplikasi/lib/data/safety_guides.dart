part of '../main.dart';

class SafetyGuide {
  const SafetyGuide({
    required this.kind,
    required this.title,
    required this.steps,
    required this.source,
    required this.verificationStatus,
  });

  final String kind;
  final String title;
  final List<String> steps;
  final String source;
  final String verificationStatus;
}

// TODO: cocokkan dengan pedoman BNPB/BPBD sebelum rilis
const _bnpb2012Source = 'Diringkas dari Buku Saku BNPB 2012.';
const _bnpb2012EditionSource =
    'Diringkas dari Buku Saku BNPB, edisi 2012.';
const _generalGuideSource = 'Arahan umum, bukan dari BNPB.';
const _bnpbVerification = 'Belum diverifikasi BPBD.';
const _generalVerification = 'Belum diverifikasi.';

const Map<String, SafetyGuide> safetyGuides = {
  'letusan gunung api': SafetyGuide(
    kind: 'Letusan Gunung Api',
    title: 'Langkah saat letusan gunung api',
    steps: [
      'Hindari lereng gunung, lembah, dan daerah aliran lahar.',
      'Pakai masker atau kain penutup hidung dan mulut.',
      'Jangan memakai lensa kontak.',
      'Pakai baju lengan panjang, celana panjang, dan topi.',
    ],
    source: _bnpb2012Source,
    verificationStatus: _bnpbVerification,
  ),
  'banjir': SafetyGuide(
    kind: 'Banjir',
    title: 'Langkah saat banjir',
    steps: [
      'Matikan listrik di rumah atau hubungi PLN.',
      'Mengungsi sedini mungkin selagi genangan masih bisa dilewati.',
      'Hindari berjalan dekat saluran air.',
    ],
    source: _bnpb2012EditionSource,
    verificationStatus: _bnpbVerification,
  ),
  'gempa bumi': SafetyGuide(
    kind: 'Gempa Bumi',
    title: 'Langkah saat gempa bumi',
    steps: [
      'Di dalam rumah, masuk ke bawah meja. Jika tidak ada, lindungi kepala dengan bantal.',
      'Jika kompor menyala, segera matikan.',
      'Jangan menggunakan lift.',
      'Di luar rumah, waspadai jatuhan kaca dan papan reklame.',
      'Setelah gempa, jauhi bangunan retak dan waspadai gempa susulan.',
    ],
    source: _bnpb2012EditionSource,
    verificationStatus: _bnpbVerification,
  ),
  'tsunami': SafetyGuide(
    kind: 'Tsunami',
    title: 'Langkah saat tsunami',
    steps: [
      'Jika di pantai terasa gempa atau air laut surut tiba-tiba, segera lari ke tempat tinggi (bukit atau bangunan tinggi) sambil memberi tahu orang lain.',
      'Jangan segera turun setelah gelombang pertama; gelombang berikutnya biasanya menyusul.',
    ],
    source: _bnpb2012EditionSource,
    verificationStatus: _bnpbVerification,
  ),
  'kebakaran hutan/lahan': SafetyGuide(
    kind: 'Kebakaran Hutan/Lahan',
    title: 'Langkah saat kebakaran hutan/lahan',
    steps: [
      'Segera laporkan ke Ketua RT atau tokoh masyarakat.',
      'Jika api terus menjalar, hubungi posko pemadam terdekat.',
      'Gunakan masker jika udara berasap.',
    ],
    source: _bnpb2012Source,
    verificationStatus: _bnpbVerification,
  ),
  'tanah longsor': SafetyGuide(
    kind: 'Tanah Longsor',
    title: 'Langkah saat tanah longsor',
    steps: [
      'Segera menjauh ke samping dari jalur longsoran menuju tempat stabil.',
      'Jangan kembali ke area longsor; waspadai longsor susulan.',
      'Hubungi petugas jika ada orang tertimbun; jangan menggali di area yang masih bergerak.',
    ],
    source: _generalGuideSource,
    verificationStatus: _generalVerification,
  ),
  'kebakaran bangunan': SafetyGuide(
    kind: 'Kebakaran Bangunan',
    title: 'Langkah saat kebakaran bangunan',
    steps: [
      'Segera keluar, jangan kembali mengambil barang.',
      'Jika ada asap, merunduk dan tutup hidung serta mulut.',
      'Jangan gunakan lift. Hubungi pemadam kebakaran setelah aman.',
    ],
    source: _generalGuideSource,
    verificationStatus: _generalVerification,
  ),
  'kekeringan': SafetyGuide(
    kind: 'Kekeringan',
    title: 'Langkah saat kekeringan',
    steps: [
      'Utamakan air bersih untuk minum dan memasak.',
      'Hemat pemakaian air.',
      'Laporkan kekurangan air ke kelurahan atau BPBD.',
    ],
    source: _generalGuideSource,
    verificationStatus: _generalVerification,
  ),
  'lainnya': SafetyGuide(
    kind: 'Lainnya',
    title: 'Langkah untuk jenis bencana lain',
    steps: [
      'Menjauh dari sumber bahaya.',
      'Ikuti arahan petugas.',
      'Hubungi bantuan darurat jika ada korban.',
    ],
    source: _generalGuideSource,
    verificationStatus: _generalVerification,
  ),
  'angin puting beliung': SafetyGuide(
    kind: 'Angin Puting Beliung',
    title: 'Langkah saat angin puting beliung',
    steps: [
      'Segera masuk ke bangunan kokoh, tutup dan kunci pintu serta jendela.',
      'Matikan listrik dan peralatan elektronik.',
      'Hindari bangunan tinggi, tiang listrik, dan papan reklame.',
    ],
    source: _bnpb2012EditionSource,
    verificationStatus: _bnpbVerification,
  ),
};

SafetyGuide? safetyGuideForKind(String kind) {
  final normalized = kind.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final key = switch (normalized) {
    'gempa' => 'gempa bumi',
    'longsor' => 'tanah longsor',
    'kebakaran' || 'kebakaran hutan' => 'kebakaran hutan/lahan',
    'kebakaran hutan dan lahan' => 'kebakaran hutan/lahan',
    'jenis lain' => 'lainnya',
    _ => normalized,
  };
  return safetyGuides[key];
}
