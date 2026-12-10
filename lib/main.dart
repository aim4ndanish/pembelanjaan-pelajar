import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const KewanganApp());

const kategori = [
  'Makanan & Minuman',
  'Pengangkutan',
  'Buku & Alat Tulis',
  'Yuran & Kolej',
  'Hiburan & Gaya Hidup',
  'Elaun / Biasiswa',
];
const warnaKategori = [
  Color(0xFF0D9488),
  Color(0xFF0EA5E9),
  Color(0xFFF59E0B),
  Color(0xFF8B5CF6),
  Color(0xFFF43F5E),
  Color(0xFF10B981),
];
Color warna(String k) {
  final i = kategori.indexOf(k);
  return i < 0 ? Colors.grey : warnaKategori[i];
}

String rm(double n) => 'RM ${n.toStringAsFixed(2)}';
String tarikh(DateTime d) {
  const b = ['Jan', 'Feb', 'Mac', 'Apr', 'Mei', 'Jun', 'Jul', 'Ogo', 'Sep', 'Okt', 'Nov', 'Dis'];
  return '${d.day} ${b[d.month - 1]} ${d.year}';
}

// ================= MODEL =================

class Transaksi {
  final int id;
  final bool masuk;
  final double jumlah;
  final String kategori, tajuk;
  final DateTime tarikh;
  Transaksi(this.id, this.masuk, this.jumlah, this.kategori, this.tajuk, this.tarikh);

  Map<String, dynamic> toJson() => {
        'id': id, 'masuk': masuk, 'jumlah': jumlah,
        'kategori': kategori, 'tajuk': tajuk, 'tarikh': tarikh.toIso8601String(),
      };
  factory Transaksi.fromJson(Map<String, dynamic> j) => Transaksi(
      j['id'], j['masuk'], (j['jumlah'] as num).toDouble(),
      j['kategori'], j['tajuk'], DateTime.parse(j['tarikh']));
}

class Tabung {
  String nama;
  double sasaran, semasa;
  Tabung(this.nama, this.sasaran, this.semasa);

  Map<String, dynamic> toJson() => {'nama': nama, 'sasaran': sasaran, 'semasa': semasa};
  factory Tabung.fromJson(Map<String, dynamic> j) => Tabung(
      j['nama'], (j['sasaran'] as num).toDouble(), (j['semasa'] as num).toDouble());
}

// ================= DATA (disimpan dalam telefon) =================

class Data extends ChangeNotifier {
  List<Transaksi> tx = [];
  List<Tabung> tabung = [];
  double had = 600;
  SharedPreferences? _p;

  Future<void> muat() async {
    _p = await SharedPreferences.getInstance();
    final s = _p!.getString('data');
    if (s != null) {
      final j = jsonDecode(s);
      tx = (j['tx'] as List).map((e) => Transaksi.fromJson(e)).toList();
      tabung = (j['tabung'] as List).map((e) => Tabung.fromJson(e)).toList();
      had = (j['had'] as num).toDouble();
    }
    notifyListeners();
  }

  void simpan() {
    _p?.setString('data', jsonEncode({
      'tx': tx.map((e) => e.toJson()).toList(),
      'tabung': tabung.map((e) => e.toJson()).toList(),
      'had': had,
    }));
    notifyListeners();
  }

  List<Transaksi> get susun => [...tx]..sort((a, b) => b.tarikh.compareTo(a.tarikh));
  double get masuk => tx.where((t) => t.masuk).fold(0, (a, t) => a + t.jumlah);
  double get keluar => tx.where((t) => !t.masuk).fold(0, (a, t) => a + t.jumlah);
  double get simpanan => tabung.fold(0, (a, g) => a + g.semasa);
  double get belanjaBulanIni {
    final n = DateTime.now();
    return tx
        .where((t) => !t.masuk && t.tarikh.year == n.year && t.tarikh.month == n.month)
        .fold(0, (a, t) => a + t.jumlah);
  }

  double ikutKategori(String k) =>
      tx.where((t) => !t.masuk && t.kategori == k).fold(0, (a, t) => a + t.jumlah);
}

// ================= APP =================

class KewanganApp extends StatelessWidget {
  const KewanganApp({super.key});
  @override
  Widget build(BuildContext context) {
    ThemeData tema(Brightness b) => ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF0D9488),
          brightness: b,
        );
    return MaterialApp(
      title: 'Kewangan Pelajar',
      debugShowCheckedModeBanner: false,
      theme: tema(Brightness.light),
      darkTheme: tema(Brightness.dark),
      home: const Utama(),
    );
  }
}

class Utama extends StatefulWidget {
  const Utama({super.key});
  @override
  State<Utama> createState() => _UtamaState();
}

class _UtamaState extends State<Utama> {
  final data = Data();
  int halaman = 0;

  @override
  void initState() {
    super.initState();
    data.muat();
  }

  void pergi(int i) => setState(() => halaman = i);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: data,
      builder: (context, _) {
        final skrin = [
          Dashboard(data: data, pergi: pergi),
          Sejarah(data: data),
          Tambah(data: data, selesai: () => pergi(0)),
          Dompet(data: data),
        ];
        return Scaffold(
          appBar: AppBar(
            title: const Text('Kewangan Pelajar', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
          body: SafeArea(child: skrin[halaman]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: halaman,
            onDestinationSelected: pergi,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Utama'),
              NavigationDestination(icon: Icon(Icons.history), label: 'Sejarah'),
              NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'Tambah'),
              NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), label: 'Dompet'),
            ],
          ),
        );
      },
    );
  }
}

// ================= WIDGET KONGSI =================

class Kad extends StatelessWidget {
  final Widget child;
  final Color? warna;
  const Kad({super.key, required this.child, this.warna});
  @override
  Widget build(BuildContext context) => Card(
        color: warna,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(padding: const EdgeInsets.all(20), child: child),
      );
}

class BarisTx extends StatelessWidget {
  final Transaksi t;
  final Data data;
  const BarisTx({super.key, required this.t, required this.data});
  @override
  Widget build(BuildContext context) {
    final c = warna(t.kategori);
    return Dismissible(
      key: ValueKey(t.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        data.tx.remove(t);
        data.simpan();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Transaksi dipadam'),
          action: SnackBarAction(label: 'Batal', onPressed: () {
            data.tx.add(t);
            data.simpan();
          }),
        ));
      },
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: c.withValues(alpha: .15),
          child: Icon(t.masuk ? Icons.south_west : Icons.north_east, color: c, size: 18),
        ),
        title: Text(t.tajuk, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${t.kategori}\n${tarikh(t.tarikh)}'),
        isThreeLine: true,
        trailing: Text('${t.masuk ? '+' : '−'}${rm(t.jumlah)}',
            style: TextStyle(fontWeight: FontWeight.bold,
                color: t.masuk ? Colors.green.shade600 : Colors.red.shade400)),
      ),
    );
  }
}

// ================= DASHBOARD =================

class Dashboard extends StatelessWidget {
  final Data data;
  final void Function(int) pergi;
  const Dashboard({super.key, required this.data, required this.pergi});

  @override
  Widget build(BuildContext context) {
    final terkini = data.susun.take(5).toList();
    final jumlahKeluar = data.keluar;
    Widget stat(String l, double v, Color c) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            Text(rm(v), style: TextStyle(color: c, fontWeight: FontWeight.bold)),
          ]),
        );
    return ListView(padding: const EdgeInsets.all(16), children: [
      Kad(
        warna: const Color(0xFF0F2E2B),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Baki semasa', style: TextStyle(color: Colors.white70)),
          Text(rm(data.masuk - data.keluar),
              style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
          const Divider(color: Colors.white24, height: 32),
          Row(children: [
            stat('Duit masuk', data.masuk, Colors.greenAccent),
            stat('Belanja', data.keluar, Colors.pinkAccent.shade100),
            stat('Simpanan', data.simpanan, Colors.amberAccent),
          ]),
        ]),
      ),
      Row(children: [
        Expanded(child: FilledButton.icon(
            onPressed: () => pergi(2), icon: const Icon(Icons.add), label: const Text('Rekod'))),
        const SizedBox(width: 8),
        Expanded(child: FilledButton.tonalIcon(
            onPressed: () => pergi(3), icon: const Icon(Icons.savings_outlined), label: const Text('Tabung'))),
      ]),
      const SizedBox(height: 16),
      Kad(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Pecahan perbelanjaan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        if (jumlahKeluar == 0) const Text('Belum ada perbelanjaan.'),
        for (final k in kategori)
          if (data.ikutKategori(k) > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(k, style: const TextStyle(fontSize: 13))),
                  Text(rm(data.ikutKategori(k)), style: const TextStyle(fontSize: 13)),
                ]),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: data.ikutKategori(k) / jumlahKeluar,
                  color: warna(k), minHeight: 8, borderRadius: BorderRadius.circular(8),
                ),
              ]),
            ),
      ])),
      Kad(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Aktiviti terkini',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
          TextButton(onPressed: () => pergi(1), child: const Text('Lihat semua')),
        ]),
        if (terkini.isEmpty) const Text('Belum ada transaksi. Tekan “Rekod” untuk bermula.'),
        for (final t in terkini) BarisTx(t: t, data: data),
      ])),
    ]);
  }
}

// ================= SEJARAH =================

class Sejarah extends StatefulWidget {
  final Data data;
  const Sejarah({super.key, required this.data});
  @override
  State<Sejarah> createState() => _SejarahState();
}

class _SejarahState extends State<Sejarah> {
  String cari = '', jenis = 'all', kat = 'all';

  @override
  Widget build(BuildContext context) {
    final senarai = widget.data.susun.where((t) =>
        (jenis == 'all' || (jenis == 'income') == t.masuk) &&
        (kat == 'all' || t.kategori == kat) &&
        t.tajuk.toLowerCase().contains(cari.toLowerCase())).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      TextField(
        decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search), hintText: 'Cari transaksi…', border: OutlineInputBorder()),
        onChanged: (v) => setState(() => cari = v),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: DropdownButtonFormField(
          initialValue: jenis, isExpanded: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: const [
            DropdownMenuItem(value: 'all', child: Text('Semua jenis')),
            DropdownMenuItem(value: 'expense', child: Text('Perbelanjaan')),
            DropdownMenuItem(value: 'income', child: Text('Duit masuk')),
          ],
          onChanged: (v) => setState(() => jenis = v!),
        )),
        const SizedBox(width: 8),
        Expanded(child: DropdownButtonFormField(
          initialValue: kat, isExpanded: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: [
            const DropdownMenuItem(value: 'all', child: Text('Semua kategori')),
            for (final k in kategori)
              DropdownMenuItem(value: k, child: Text(k, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setState(() => kat = v!),
        )),
      ]),
      const SizedBox(height: 12),
      if (senarai.isEmpty)
        const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('Tiada transaksi ditemui.'))),
      for (final t in senarai) BarisTx(t: t, data: widget.data),
      if (senarai.isNotEmpty)
        const Padding(padding: EdgeInsets.only(top: 8),
            child: Text('Leret ke kiri untuk padam.', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey))),
    ]);
  }
}

// ================= TAMBAH =================

class Tambah extends StatefulWidget {
  final Data data;
  final VoidCallback selesai;
  const Tambah({super.key, required this.data, required this.selesai});
  @override
  State<Tambah> createState() => _TambahState();
}

class _TambahState extends State<Tambah> {
  final borang = GlobalKey<FormState>();
  final jumlahC = TextEditingController(), tajukC = TextEditingController();
  bool masuk = false;
  String kat = kategori[0];
  DateTime tarikhPilih = DateTime.now();

  void tambahCepat(double n) {
    final v = (double.tryParse(jumlahC.text) ?? 0) + n;
    jumlahC.text = v.toStringAsFixed(2);
  }

  void simpan() {
    if (!borang.currentState!.validate()) return;
    widget.data.tx.add(Transaksi(DateTime.now().millisecondsSinceEpoch, masuk,
        double.parse(jumlahC.text), kat, tajukC.text.trim(), tarikhPilih));
    widget.data.simpan();
    jumlahC.clear();
    tajukC.clear();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaksi disimpan')));
    widget.selesai();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: borang,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Perbelanjaan (−)')),
            ButtonSegment(value: true, label: Text('Duit masuk (+)')),
          ],
          selected: {masuk},
          onSelectionChanged: (s) => setState(() {
            masuk = s.first;
            if (masuk) kat = 'Elaun / Biasiswa';
          }),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: jumlahC,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          decoration: const InputDecoration(labelText: 'Jumlah (RM)', border: OutlineInputBorder()),
          validator: (v) {
            final n = double.tryParse(v ?? '');
            return (n == null || n < 0.1) ? 'Masukkan jumlah sekurang-kurangnya RM 0.10' : null;
          },
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final n in [5.0, 10.0, 20.0, 50.0])
            ActionChip(label: Text('+ RM ${n.toInt()}'), onPressed: () => tambahCepat(n)),
        ]),
        const SizedBox(height: 16),
        DropdownButtonFormField(
          initialValue: kat, isExpanded: true,
          decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
          items: [for (final k in kategori) DropdownMenuItem(value: k, child: Text(k))],
          onChanged: (v) => setState(() => kat = v!),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          icon: const Icon(Icons.calendar_today),
          label: Text('Tarikh: ${tarikh(tarikhPilih)}'),
          onPressed: () async {
            final d = await showDatePicker(context: context, initialDate: tarikhPilih,
                firstDate: DateTime(2020), lastDate: DateTime(2100));
            if (d != null) setState(() => tarikhPilih = d);
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: tajukC,
          decoration: const InputDecoration(
              labelText: 'Keterangan', hintText: 'Contoh: Makan tengah hari', border: OutlineInputBorder()),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Sila isi keterangan' : null,
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: simpan,
            child: const Padding(padding: EdgeInsets.all(12), child: Text('Simpan transaksi'))),
        const SizedBox(height: 24),
        const Kad(
          warna: Color(0xFF0F2E2B),
          child: Text(
            'Formula bajet 50/30/20\n\n'
            '50% Keperluan: makanan, pengangkutan, yuran.\n'
            '30% Kehendak: hiburan, kopi, aktiviti rakan.\n'
            '20% Simpanan: tabung kecemasan dan masa depan.',
            style: TextStyle(color: Colors.white, height: 1.6),
          ),
        ),
      ]),
    );
  }
}

// ================= DOMPET SISWA =================

class Dompet extends StatelessWidget {
  final Data data;
  const Dompet({super.key, required this.data});

  Future<String?> mintaNombor(BuildContext context, String tajuk, {String awal = ''}) {
    final c = TextEditingController(text: awal);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tajuk),
        content: TextField(controller: c, autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(prefixText: 'RM ')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Simpan')),
        ],
      ),
    );
  }

  void ciptaTabung(BuildContext context) {
    final nama = TextEditingController(), sasaran = TextEditingController(), awal = TextEditingController(text: '0');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cipta tabung simpanan'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nama, decoration: const InputDecoration(labelText: 'Nama tabung')),
          TextField(controller: sasaran, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Sasaran (RM)')),
          TextField(controller: awal, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Simpanan awal (RM)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
          FilledButton(
            onPressed: () {
              final t = double.tryParse(sasaran.text) ?? 0;
              if (nama.text.trim().isEmpty || t < 10) return;
              data.tabung.add(Tabung(nama.text.trim(), t, double.tryParse(awal.text) ?? 0));
              data.simpan();
              Navigator.pop(ctx);
            },
            child: const Text('Simpan tabung'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final belanja = data.belanjaBulanIni;
    final pc = data.had > 0 ? belanja / data.had : 0.0;
    final warnaBar = pc > 1 ? Colors.red : pc > .8 ? Colors.amber : const Color(0xFF0D9488);
    final mesej = pc > 1
        ? 'Anda telah melebihi had bajet bulan ini.'
        : pc > .8 ? 'Hampir mencapai had. Berjimat sedikit.' : 'Perbelanjaan masih terkawal.';
    return ListView(padding: const EdgeInsets.all(16), children: [
      Kad(
        warna: const Color(0xFF0F2E2B),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Kad digital siswa', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 20),
          const Text('Jumlah simpanan terkumpul', style: TextStyle(color: Colors.white70)),
          Text(rm(data.simpanan),
              style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
        ]),
      ),
      Kad(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('Had bajet bulan ini',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
          TextButton(
            onPressed: () async {
              final v = double.tryParse(await mintaNombor(context, 'Ubah had bajet',
                      awal: data.had.toStringAsFixed(0)) ?? '');
              if (v != null && v > 0) {
                data.had = v;
                data.simpan();
              }
            },
            child: const Text('Ubah had'),
          ),
        ]),
        Row(children: [
          Expanded(child: Text('Dibelanjakan: ${rm(belanja)}')),
          Text('Had: ${rm(data.had)}'),
        ]),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: pc.clamp(0, 1).toDouble(), color: warnaBar,
            minHeight: 12, borderRadius: BorderRadius.circular(12)),
        const SizedBox(height: 8),
        Text(mesej, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 8),
        Text('Baki had: ${rm((data.had - belanja).clamp(0, double.infinity).toDouble())}  •  '
            '${data.tx.length} rekod  •  ${data.tabung.length} tabung',
            style: const TextStyle(fontSize: 13)),
      ])),
      Row(children: [
        const Expanded(child: Text('Tabung simpanan',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
        FilledButton.icon(onPressed: () => ciptaTabung(context),
            icon: const Icon(Icons.add), label: const Text('Cipta tabung')),
      ]),
      const SizedBox(height: 12),
      if (data.tabung.isEmpty)
        const Kad(child: Text('Belum ada tabung. Cipta tabung pertama anda.')),
      for (final g in data.tabung)
        Kad(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(g.nama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: () {
              data.tabung.remove(g);
              data.simpan();
            }),
          ]),
          Text('${rm(g.semasa)} daripada ${rm(g.sasaran)}'),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (g.semasa / g.sasaran).clamp(0, 1).toDouble(), minHeight: 10,
            color: g.semasa >= g.sasaran ? Colors.green : null,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: Text(g.semasa >= g.sasaran
                ? 'Sasaran tercapai!'
                : '${(g.semasa / g.sasaran * 100).toStringAsFixed(0)}% tercapai',
                style: const TextStyle(fontSize: 12))),
            TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Tambah simpanan'),
              onPressed: () async {
                final v = double.tryParse(await mintaNombor(context, 'Tambah ke ${g.nama}') ?? '');
                if (v != null && v > 0) {
                  g.semasa += v;
                  data.simpan();
                }
              },
            ),
          ]),
        ])),
    ]);
  }
}
