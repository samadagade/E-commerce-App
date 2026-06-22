import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce/features/seller/presentation/order_status.dart';
import 'package:flutter/material.dart';


/// Seller-facing screen. This is the missing half of the manual-UPI flow:
/// it's where YOU (the seller) look at orders marked "pending", go check
/// your bank/UPI app for the matching credit, then Approve or Reject -
/// and later progress approved orders to Shipped / Delivered.
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _tabs = [
    ('All', null),
    ('Pending', OrderStatus.pending),
    ('Approved', OrderStatus.approved),
    ('Shipped', OrderStatus.shipped),
    ('Delivered', OrderStatus.delivered),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _updateStatus(String orderId, OrderStatus newStatus) async {
    await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
      'status': newStatus.name,
      'statusHistory': FieldValue.arrayUnion([
        {'status': newStatus.name, 'at': Timestamp.now()}
      ]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _confirmAndUpdate(
      BuildContext context, String orderId, OrderStatus newStatus) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(newStatus.nextActionLabel ?? newStatus.label),
        content: Text(newStatus == OrderStatus.approved
            ? 'Confirm that you have verified this payment in your bank/UPI app.'
            : newStatus == OrderStatus.rejected
                ? 'Mark this order as rejected? The buyer will be notified.'
                : 'Update this order to "${newStatus.label}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: newStatus.color),
            child: Text('Confirm',
                style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _updateStatus(orderId, newStatus);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Text('Orders'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFFF8F9FB),
        foregroundColor: Colors.black87,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Colors.black87,
          unselectedLabelColor: Colors.black45,
          indicatorColor: Theme.of(context).colorScheme.primary,
          tabs: _tabs.map((t) => Tab(text: t.$1)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _tabs.map((t) => _ordersList(t.$2)).toList(),
      ),
    );
  }

  Widget _ordersList(OrderStatus? filter) {
    final query = FirebaseFirestore.instance
        .collection('orders')
        .orderBy('createdAt', descending: true);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        var docs = snapshot.data?.docs ?? [];
        if (filter != null) {
          docs = docs
              .where((d) =>
                  OrderStatusX.fromString(d.data()['status'] as String?) ==
                  filter)
              .toList();
        }

        if (docs.isEmpty) {
          return Center(
            child: Text(
              filter == null ? 'No orders yet.' : 'No ${filter.shortLabel.toLowerCase()} orders.',
              style: const TextStyle(color: Colors.black45),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: docs.length,
          itemBuilder: (context, i) => _orderCard(docs[i]),
        );
      },
    );
  }

  Widget _orderCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final orderId = doc.id;
    final status = OrderStatusX.fromString(data['status'] as String?);
    final items = (data['items'] as List?) ?? [];
    final grandTotal = (data['grandTotal'] as num?)?.toDouble() ?? 0.0;
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    final totalQty = items.fold<int>(
        0, (sum, raw) => sum + ((Map.from(raw)['quantity'] ?? 1) as int));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        shape: const RoundedRectangleBorder(side: BorderSide.none),
        title: Text(orderId,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              _statusChip(status),
              const SizedBox(width: 8),
              Text('$totalQty item${totalQty == 1 ? '' : 's'}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('₹${grandTotal.toStringAsFixed(2)}',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(width: 24),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (createdAt != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(_formatDate(createdAt),
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black45)),
                  ),
                const Divider(height: 1),
                const SizedBox(height: 8),
                ...items.map((raw) {
                  final item = Map<String, dynamic>.from(raw as Map);
                  final title = item['title']?.toString() ??
                      'Product ${item['productId']}';
                  final qty = item['quantity'] ?? 1;
                  final price = (item['price'] as num?)?.toDouble() ?? 0.0;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                            child: Text('$title  ×$qty',
                                style: const TextStyle(fontSize: 13))),
                        Text('₹${(price * qty).toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 14),
                _actionRow(orderId, status),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(OrderStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: status.bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: status.color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 12, color: status.color),
          const SizedBox(width: 4),
          Text(status.shortLabel,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: status.color)),
        ],
      ),
    );
  }

  Widget _actionRow(String orderId, OrderStatus status) {
    if (status == OrderStatus.pending) {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () =>
                  _confirmAndUpdate(context, orderId, OrderStatus.approved),
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: const Text('Approve'),
              style: ElevatedButton.styleFrom(
                backgroundColor: OrderStatus.approved.color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () =>
                  _confirmAndUpdate(context, orderId, OrderStatus.rejected),
              icon: const Icon(Icons.cancel_outlined, size: 18),
              label: const Text('Reject'),
              style: OutlinedButton.styleFrom(
                foregroundColor: OrderStatus.rejected.color,
                side: BorderSide(color: OrderStatus.rejected.color),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      );
    }

    final next = status.next;
    if (next == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(
          status == OrderStatus.delivered
              ? 'Order completed.'
              : 'No further action.',
          style: const TextStyle(fontSize: 12.5, color: Colors.black45),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => _confirmAndUpdate(context, orderId, next),
        icon: Icon(next.icon, size: 18),
        label: Text(status.nextActionLabel ?? next.label),
        style: ElevatedButton.styleFrom(
          backgroundColor: next.color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  String _formatDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year}  '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }
}