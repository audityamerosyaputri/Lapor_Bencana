class SafetyGuideSection {
  const SafetyGuideSection({
    required this.title,
    required this.steps,
    required this.sourceLabel,
    required this.sourceReference,
  });

  final String title;
  final List<String> steps;
  final String sourceLabel;
  final String sourceReference;
}

class SafetyGuide {
  const SafetyGuide({
    required this.title,
    required this.steps,
    required this.source,
    required this.verificationStatus,
    this.sections = const [],
  });

  final String title;
  final List<String> steps;

  /// Source label shown to users; retained for compatibility with existing UI.
  final String source;

  /// Kept as a compatibility field for existing callers.
  final String verificationStatus;

  /// Separate source groups are used when one app category combines guidance.
  final List<SafetyGuideSection> sections;
}

const _bnpbSource =
    'Diringkas dari Buku Saku BNPB 2012. Belum diverifikasi BPBD.';
const _generalSource = 'Arahan umum, bukan dari BNPB. Belum diverifikasi.';

const _volcanoSection = SafetyGuideSection(
  title: 'Letusan Gunung Api',
  steps: [
    'Hindari lereng gunung, lembah, dan daerah aliran lahar.',
    'Pakai masker atau kain penutup hidung dan mulut.',
    'Jangan memakai lensa kontak.',
    'Pakai baju lengan panjang, celana panjang, dan topi.',
  ],
  sourceLabel: _bnpbSource,
  sourceReference: 'Buku Saku BNPB Edisi 2012, halaman cetak 15.',
);

const _wildfireSection = SafetyGuideSection(
  title: 'Kebakaran Hutan dan Lahan',
  steps: [
    'Segera laporkan ke Ketua RT atau tokoh masyarakat.',
    'Jika api terus menjalar, hubungi posko pemadam terdekat.',
    'Gunakan masker jika udara berasap.',
  ],
  sourceLabel: _bnpbSource,
  sourceReference: 'Buku Saku BNPB Edisi 2012, halaman cetak 36.',
);

const _buildingFireSection = SafetyGuideSection(
  title: 'Kebakaran Bangunan',
  steps: [
    'Segera keluar, jangan kembali mengambil barang.',
    'Jika ada asap, merunduk dan tutup hidung serta mulut.',
    'Jangan gunakan lift. Hubungi pemadam kebakaran setelah aman.',
  ],
  sourceLabel: _generalSource,
  sourceReference: '',
);

const _landslideSection = SafetyGuideSection(
  title: 'Tanah Longsor',
  steps: [
    'Segera menjauh ke samping dari jalur longsoran menuju tempat stabil.',
    'Jangan kembali ke area longsor; waspadai longsor susulan.',
    'Hubungi petugas jika ada orang tertimbun; jangan menggali di area yang masih bergerak.',
  ],
  sourceLabel: _generalSource,
  sourceReference: '',
);

const _droughtSection = SafetyGuideSection(
  title: 'Kekeringan',
  steps: [
    'Utamakan air bersih untuk minum dan memasak.',
    'Hemat pemakaian air.',
    'Laporkan kekurangan air ke kelurahan atau BPBD.',
  ],
  sourceLabel: _generalSource,
  sourceReference: '',
);

const _otherSection = SafetyGuideSection(
  title: 'Jenis Lain',
  steps: [
    'Menjauh dari sumber bahaya.',
    'Ikuti arahan petugas.',
    'Hubungi bantuan darurat jika ada korban.',
  ],
  sourceLabel: _generalSource,
  sourceReference: '',
);

const _floodSection = SafetyGuideSection(
  title: 'Banjir',
  steps: [
    'Matikan listrik dan jauhi kabel serta peralatan listrik.',
    'Pindah ke tempat yang lebih tinggi.',
    'Jangan berjalan atau berkendara di air banjir yang deras.',
    'Bawa dokumen penting, obat, dan senter.',
    'Ikuti arahan petugas.',
  ],
  sourceLabel: _generalSource,
  sourceReference: '',
);

const _earthquakeSection = SafetyGuideSection(
  title: 'Gempa Bumi',
  steps: [
    'Lindungi kepala dan leher, merunduk di bawah meja kokoh, tahan sampai guncangan berhenti.',
    'Jauhi kaca, jendela, dan lemari.',
    'Di luar ruangan menjauh dari bangunan, tiang, dan kabel.',
    'Setelah berhenti, keluar dengan hati-hati dan waspadai gempa susulan.',
    'Di daerah pesisir, jika guncangan kuat dan lama, segera menuju tempat tinggi tanpa menunggu peringatan.',
  ],
  sourceLabel: _generalSource,
  sourceReference: '',
);

const _windSection = SafetyGuideSection(
  title: 'Angin Puting Beliung',
  steps: [
    'Berlindung di bangunan yang kokoh.',
    'Jauhi jendela, pohon, baliho, dan tiang.',
    'Matikan listrik atau gas jika aman.',
    'Jangan berteduh di bawah pohon besar atau bangunan yang tidak kokoh.',
  ],
  sourceLabel: _generalSource,
  sourceReference: '',
);

SafetyGuide _singleGuide(SafetyGuideSection section) => SafetyGuide(
  title: section.title,
  steps: section.steps,
  source: section.sourceLabel,
  verificationStatus: section.sourceLabel,
  sections: [section],
);

final safetyGuides = <String, SafetyGuide>{
  'banjir': SafetyGuide(
    title: 'Banjir',
    steps: _floodSection.steps,
    source: _generalSource,
    verificationStatus: _generalSource,
    sections: [_floodSection],
  ),
  'gempa bumi': SafetyGuide(
    title: 'Gempa Bumi',
    steps: _earthquakeSection.steps,
    source: _generalSource,
    verificationStatus: _generalSource,
    sections: [_earthquakeSection],
  ),
  'angin puting beliung': SafetyGuide(
    title: 'Angin Puting Beliung',
    steps: _windSection.steps,
    source: _generalSource,
    verificationStatus: _generalSource,
    sections: [_windSection],
  ),
  'erupsi gunung api': SafetyGuide(
    title: 'Letusan Gunung Api',
    steps: _volcanoSection.steps,
    source: _bnpbSource,
    verificationStatus: _bnpbSource,
    sections: [_volcanoSection],
  ),
  'kebakaran': SafetyGuide(
    title: 'Kebakaran',
    steps: [..._wildfireSection.steps, ..._buildingFireSection.steps],
    source: _bnpbSource,
    verificationStatus: _bnpbSource,
    sections: [_wildfireSection, _buildingFireSection],
  ),
  'tanah longsor': SafetyGuide(
    title: 'Tanah Longsor',
    steps: _landslideSection.steps,
    source: _generalSource,
    verificationStatus: _generalSource,
    sections: [_landslideSection],
  ),
  'kekeringan': SafetyGuide(
    title: 'Kekeringan',
    steps: _droughtSection.steps,
    source: _generalSource,
    verificationStatus: _generalSource,
    sections: [_droughtSection],
  ),
  'jenis lain': SafetyGuide(
    title: 'Jenis Lain',
    steps: _otherSection.steps,
    source: _generalSource,
    verificationStatus: _generalSource,
    sections: [_otherSection],
  ),
};

SafetyGuide safetyGuideForHazard(String hazard) {
  final normalized = hazard.trim().toLowerCase();
  if (normalized == 'erupsi gunung api' ||
      normalized == 'letusan gunung api' ||
      normalized == 'gunung api' ||
      normalized == 'gunungapi' ||
      normalized == 'erupsi') {
    return safetyGuides['erupsi gunung api']!;
  }
  if (normalized.startsWith('kebakaran hutan') ||
      normalized.startsWith('kebakaran lahan')) {
    return _singleGuide(_wildfireSection);
  }
  if (normalized.startsWith('kebakaran bangunan')) {
    return _singleGuide(_buildingFireSection);
  }
  if (normalized == 'kebakaran') return safetyGuides['kebakaran']!;
  if (normalized == 'gempa') return safetyGuides['gempa bumi']!;
  if (normalized == 'angin kencang') {
    return safetyGuides['angin puting beliung']!;
  }
  if (normalized == 'tsunami' ||
      normalized == 'bencana lainnya' ||
      normalized == 'jenis lain') {
    return _singleGuide(_otherSection);
  }
  return safetyGuides[normalized] ?? safetyGuides['jenis lain']!;
}
