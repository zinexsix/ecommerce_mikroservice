import 'package:flutter/material.dart';
import 'main.dart';
import 'order_page.dart'; // BARU
import 'product.dart';
import 'product_api.dart';

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});
  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  List<Product> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await api.getAll();
      if (!mounted) return;
      setState(() {
        _items = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _run(Future<void> Function() job, String ok) async {
    try {
      await job();
      if (mounted) snack(context, ok);
      await _reload();
    } catch (e) {
      if (mounted) snack(context, '$e');
    }
  }

  Future<void> _add() async {
    final p = await showProductForm(context);
    if (p != null) _run(() => api.create(p), 'Produk berhasil dibuat');
  }

  Future<void> _edit(Product current) async {
    final p = await showProductForm(context, product: current);
    if (p != null) {
      _run(() => api.update(current.id!, p), 'Produk berhasil diperbarui');
    }
  }

  Future<void> _delete(Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: Text('Hapus "${p.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true) _run(() => api.delete(p.id!), 'Produk berhasil dihapus');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aplikasi Produk'),
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        actions: [
          // BARU: tombol ke halaman riwayat order
          IconButton(
            tooltip: 'Riwayat Order',
            icon: const Icon(Icons.receipt_long),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrderListPage()),
            ),
          ),
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: Builder(builder: (context) {
        if (_loading && _items.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (_error != null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Gagal terhubung ke ${ProductApi.baseUrl}\n$_error',
                    textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: _reload, child: const Text('Coba lagi')),
              ]),
            ),
          );
        }
        if (_items.isEmpty) {
          return const Center(child: Text('Belum ada produk. Tekan Tambah.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
          itemCount: _items.length,
          itemBuilder: (_, i) {
            final p = _items[i];
            return Card(
              child: ListTile(
                title: Text(p.name,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${rupiah(p.price)}  •  Stok: ${p.stock}'),
                onTap: () async {
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => ProductDetailPage(id: p.id!)));
                  _reload();
                },
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit, color: Colors.orange),
                    onPressed: () => _edit(p),
                  ),
                  IconButton(
                    tooltip: 'Hapus',
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _delete(p),
                  ),
                ]),
              ),
            );
          },
        );
      }),
    );
  }
}