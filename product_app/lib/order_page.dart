import 'package:flutter/material.dart';
import 'main.dart';
import 'order.dart';
import 'order_api.dart';

class OrderListPage extends StatefulWidget {
  const OrderListPage({super.key});
  @override
  State<OrderListPage> createState() => _OrderListPageState();
}

class _OrderListPageState extends State<OrderListPage> {
  late final Future<List<Order>> _future = orderApi.getAll();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Order')),
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.hasError) return Center(child: Text('${s.error}'));
          final orders = s.data!;
          if (orders.isEmpty) return const Center(child: Text('Belum ada order'));
          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (_, i) {
              final o = orders[i];
              return Card(
                child: ListTile(
                  title: Text('Order #${o.id}'),
                  subtitle: Text('${o.createdAt}'.substring(0, 16)),
                  trailing: Text(rupiah(o.total)),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => OrderDetailPage(id: o.id)),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class OrderDetailPage extends StatefulWidget {
  final int id;
  const OrderDetailPage({super.key, required this.id});
  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late final Future<Order> _future = orderApi.getOne(widget.id);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order #${widget.id}')),
      body: FutureBuilder<Order>(
        future: _future,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.hasError) return Center(child: Text('${s.error}'));
          final o = s.data!;
          return ListView(children: [
            for (final item in o.items)
              ListTile(
                title: Text(item.productName),
                subtitle: Text('${item.quantity} x ${rupiah(item.price)}'),
                trailing: Text(rupiah(item.subtotal)),
              ),
            const Divider(),
            ListTile(
              title: const Text('Total'),
              trailing: Text(rupiah(o.total)),
            ),
          ]);
        },
      ),
    );
  }
}