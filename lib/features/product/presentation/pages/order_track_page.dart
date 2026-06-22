import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce/features/seller/presentation/order_status.dart';
import 'package:flutter/material.dart';


/// Shown to the BUYER after they submit a payment. Listens live to the
/// order document so the moment the seller approves / ships / delivers,
/// this screen updates automatically - this is how the user "knows" their
/// payment actually went through, instead of just trusting a one-time popup.
class OrderTrackingScreen extends StatelessWidget {
  final String orderId;

  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    final orderRef =
        FirebaseFirestore.instance.collection('orders').doc(orderId);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Text('Track Order'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFFF8F9FB),
        foregroundColor: Colors.black87,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: orderRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Order not found.'));
          }

          final data = snapshot.data!.data()!;
          final status = OrderStatusX.fromString(data['status'] as String?);
          final items = (data['items'] as List?) ?? [];
          final grandTotal = (data['grandTotal'] as num?)?.toDouble() ?? 0.0;
          final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
          final history = (data['statusHistory'] as List?) ?? [];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _headerCard(status, orderId, createdAt, grandTotal),
              const SizedBox(height: 20),
              if (status == OrderStatus.rejected)
                _rejectedCard(status)
              else
                _timelineCard(status, history),
              const SizedBox(height: 20),
              _itemsCard(items, grandTotal),
            ],
          );
        },
      ),
    );
  }

  Widget _headerCard(OrderStatus status, String orderId, DateTime? createdAt,
      double grandTotal) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: status.bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: status.color.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: status.color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(status.icon, color: status.color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.label,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: status.color,
                      ),
                    ),
                    Text(
                      'Order #$orderId',
                      style: const TextStyle(
                          fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            status.userMessage,
            style: const TextStyle(fontSize: 13.5, color: Colors.black87),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (createdAt != null)
                Text(
                  _formatDate(createdAt),
                  style: const TextStyle(fontSize: 12, color: Colors.black45),
                ),
              Text(
                '₹${grandTotal.toStringAsFixed(2)}',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rejectedCard(OrderStatus status) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: status.bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: status.color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.support_agent_rounded, color: status.color, size: 28),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Need help? Reach out to support with a screenshot of your payment confirmation.',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timelineCard(OrderStatus status, List history) {
    final steps = OrderStatusX.timeline;
    final currentIndex = steps.indexOf(status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: List.generate(steps.length, (i) {
          final step = steps[i];
          final isDone = i < currentIndex;
          final isCurrent = i == currentIndex;
          final isLast = i == steps.length - 1;
          final timeForStep = _timeForStatus(history, step);

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (isDone || isCurrent)
                            ? step.color
                            : Colors.grey.shade200,
                      ),
                      child: Icon(
                        isDone ? Icons.check_rounded : step.icon,
                        size: 16,
                        color: (isDone || isCurrent)
                            ? Colors.white
                            : Colors.grey.shade500,
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: isDone
                              ? step.color
                              : Colors.grey.shade200,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.label,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: (isDone || isCurrent)
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: (isDone || isCurrent)
                                ? Colors.black87
                                : Colors.grey.shade500,
                          ),
                        ),
                        if (timeForStep != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              _formatDate(timeForStep),
                              style: const TextStyle(
                                  fontSize: 11.5, color: Colors.black45),
                            ),
                          )
                        else if (isCurrent)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'In progress...',
                              style: TextStyle(
                                  fontSize: 11.5, color: step.color),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _itemsCard(List items, double grandTotal) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Order Summary',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...items.map((raw) {
            final item = Map<String, dynamic>.from(raw as Map);
            final title = item['title']?.toString() ?? 'Item';
            final qty = item['quantity'] ?? 1;
            final price = (item['price'] as num?)?.toDouble() ?? 0.0;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text('$title  ×$qty',
                        style: const TextStyle(fontSize: 13.5)),
                  ),
                  Text('₹${(price * qty).toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w600)),
                ],
              ),
            );
          }),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Paid',
                  style:
                      TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold)),
              Text('₹${grandTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontSize: 14.5, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  DateTime? _timeForStatus(List history, OrderStatus status) {
    for (final raw in history) {
      final entry = Map<String, dynamic>.from(raw as Map);
      if (entry['status'] == status.name) {
        final ts = entry['at'];
        if (ts is Timestamp) return ts.toDate();
      }
    }
    return null;
  }

  String _formatDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year}  '
        '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }
}