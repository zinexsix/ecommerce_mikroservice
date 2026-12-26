import 'package:flutter/material.dart';
import 'product.dart';
import 'list_page.dart';
import 'order_api.dart'; // BARU
import 'product_api.dart';

void main() => runApp(const MyApp());

final api = ProductApi();

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Aplikasi Produk',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        home: const ProductListPage(),
      );
}

String rupiah(num v) => 'Rp ${v == v.roundToDouble() ? v.toInt() : v}';

void snack(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

/// Dialog tambah/edit. Return Product kalau disimpan.
Future<Product?> showProductForm(BuildContext context, {Product? product}) {
  final name = TextEditingController(text: product?.name);
  final desc = TextEditingController(text: product?.description);
  final price = TextEditingController(
      text: product == null ? '' : product.price.toString().replaceAll(RegExp(r'\.0$'), ''));
  final stock = TextEditingController(text: product?.stock.toString());
  final key = GlobalKey<FormState>();

  return showDialog<Product>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(product == null ? 'Tambah Produk' : 'Edit Produk'),
      content: Form(
        key: key,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Nama Produk'),
              validator: (v) => v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
            ),
            TextFormField(
              controller: desc,
              decoration: const InputDecoration(labelText: 'Deskripsi'),
            ),
            TextFormField(
              controller: price,
              decoration: const InputDecoration(labelText: 'Harga'),
              keyboardType: TextInputType.number,
              validator: (v) =>
                  double.tryParse(v ?? '') == null ? 'Harus angka' : null,
            ),
            TextFormField(
              controller: stock,
              decoration: const InputDecoration(labelText: 'Stok'),
              keyboardType: TextInputType.number,
              validator: (v) =>
                  int.tryParse(v ?? '') == null ? 'Harus bilangan bulat' : null,
            ),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton.tonal(
          onPressed: () {
            if (!key.currentState!.validate()) return;
            Navigator.pop(
              context,
              Product(
                name: name.text.trim(),
                description: desc.text.trim(),
                price: double.parse(price.text),
                stock: int.parse(stock.text),
              ),
            );
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
}

class ProductDetailPage extends StatefulWidget {
  final int id;
  const ProductDetailPage({super.key, required this.id});
  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late Future<Product> _future = api.getOne(widget.id);

  // BARU: dialog jumlah, lalu kirim order
  Future<void> _order(Product p) async {
    final qty = TextEditingController(text: '1');
    final jumlah = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Pesan ${p.name}'),
        content: TextField(
          controller: qty,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Jumlah'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, int.tryParse(qty.text) ?? 0),
              child: const Text('Pesan')),
        ],
      ),
    );
    if (jumlah == null || !mounted) return; // dibatalkan
    if (jumlah < 1) {
      snack(context, 'Jumlah minimal 1');
      return;
    }
    try {
      final order = await orderApi.create(p.id!, jumlah);
      if (!mounted) return;
      snack(context, 'Order #${order.id} berhasil');
      setState(() {
        _future = api.getOne(widget.id); // ambil stok terbaru
      });
    } catch (e) {
      if (mounted) snack(context, '$e');
    }
  }

  Future<void> _edit(Product current) async {
    final p = await showProductForm(context, product: current);
    if (p == null) return;
    try {
      await api.update(widget.id, p);
      if (!mounted) return;
      snack(context, 'Produk berhasil diperbarui');
      setState(() {
        _future = api.getOne(widget.id);
      });
    } catch (e) {
      if (mounted) snack(context, '$e');
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: const Text('Yakin ingin menghapus produk ini?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await api.delete(widget.id);
      if (!mounted) return;
      snack(context, 'Produk berhasil dihapus');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) snack(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Produk'),
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
      ),
      body: FutureBuilder<Product>(
        future: _future,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.hasError) return Center(child: Text('${s.error}'));
          final p = s.data!;
          const st = TextStyle(fontSize: 20);
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Icon(Icons.shopping_bag, size: 96, color: cs.primary)),
              const SizedBox(height: 24),
              Text('Nama Produk: ${p.name}', style: st),
              const SizedBox(height: 16),
              Text('Deskripsi: ${p.description}', style: st),
              const SizedBox(height: 16),
              Text('Harga: ${rupiah(p.price)}', style: st),
              const SizedBox(height: 16),
              Text('Stok: ${p.stock}', style: st),
              const SizedBox(height: 32),
              // BARU: tombol Pesan
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: p.stock > 0 ? () => _order(p) : null,
                  icon: const Icon(Icons.shopping_cart),
                  label: Text(p.stock > 0 ? 'Pesan' : 'Stok habis'),
                ),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.orange[800]),
                    onPressed: () => _edit(p),
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red[700]),
                    onPressed: _delete,
                    icon: const Icon(Icons.delete),
                    label: const Text('Hapus'),
                  ),
                ),
              ]),
            ]),
          );
        },
      ),
    );
  }
}