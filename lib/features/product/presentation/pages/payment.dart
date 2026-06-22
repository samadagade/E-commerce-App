import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce/features/product/domain/entity/product_model.dart';
import 'package:ecommerce/features/product/presentation/pages/order_track_page.dart';
import 'package:ecommerce/features/seller/presentation/order_status.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

// ─── YOUR UPI DETAILS ────────────────────────────────────────────────────────
const String _upiId = 'samarthdagade-1@okhdfcbank'; // ← Replace with your UPI ID
const String _upiName = 'Samarth Dagade'; // ← Replace with your name / shop name
// ─────────────────────────────────────────────────────────────────────────────

class CheckoutPage extends StatefulWidget {
  final List<ProductModel> products;

  const CheckoutPage({
    super.key,
    required this.products,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  late List<ProductModel> items;
  late String orderId;
  bool isPaying = false;

  @override
  void initState() {
    super.initState();
    items = List<ProductModel>.from(widget.products);
    orderId = generateOrderId();
  }

  String generateOrderId() {
    final epoch = DateTime.now().millisecondsSinceEpoch;
    final random = Random().nextInt(9999);
    return 'ORD_${epoch}_$random';
  }

  double get grandTotal {
    return items.fold(0.0, (sum, item) {
      return sum + (item.price * item.quantity);
    });
  }

  double get subTotal {
    return items.fold(0, (sum, item) => sum + (item.price * item.quantity));
  }

  int get totalItems {
    return items.fold<int>(0, (sum, item) => sum + item.quantity);
  }

  void increaseQuantity(int index) {
    setState(() {
      final item = items[index];
      items[index] = item.copyWith(quantity: item.quantity + 1);
    });
  }

  void decreaseQuantity(int index) {
    if (items[index].quantity > 1) {
      setState(() {
        final item = items[index];
        items[index] = item.copyWith(quantity: item.quantity - 1);
      });
    }
  }

  void removeItem(int index) {
    setState(() {
      items.removeAt(index);
    });
    if (items.isEmpty && mounted) {
      Navigator.pop(context);
    }
  }

  // ── UPI QR ────────────────────────────────────────────────────────────────

  String get _upiUrl {
    final amount = grandTotal.toStringAsFixed(2);
    final note = Uri.encodeComponent('Payment for $orderId');
    final name = Uri.encodeComponent(_upiName);
    return 'upi://pay?pa=$_upiId&pn=$name&am=$amount&cu=INR&tn=$note';
  }

  Future<void> onPayNow() async {
    await _showQrDialog();
  }

  Future<void> _showQrDialog() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UpiQrDialog(
        upiUrl: _upiUrl,
        amount: grandTotal,
        upiId: _upiId,
        onPaid: () async {
          Navigator.pop(context);
          await _saveOrderToFirestore();
          await _showSubmittedPopup();
        },
        onCancel: () => Navigator.pop(context),
      ),
    );
  }

  /// Saves the order as PENDING - this is NOT a confirmed payment, it's the
  /// buyer's claim that they paid. A seller must verify it manually in the
  /// Admin Orders screen before it becomes "approved".
  Future<void> _saveOrderToFirestore() async {
    try {
      await FirebaseFirestore.instance.collection('orders').doc(orderId).set({
        'orderId': orderId,
        'userId': FirebaseAuth.instance.currentUser?.uid,
        'paymentMethod': 'UPI QR',
        'upiId': _upiId,
        'items': items
            .map((e) => {
                  'productId': e.id,
                  'title': e.title,
                  'price': e.price,
                  'quantity': e.quantity,
                })
            .toList(),
        'subTotal': subTotal,
        'grandTotal': grandTotal,
        'status': OrderStatus.pending.name,
        'statusHistory': [
          {'status': OrderStatus.pending.name, 'at': Timestamp.now()}
        ],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Firestore save error: $e');
    }
  }

  // ── PDF ───────────────────────────────────────────────────────────────────

  Future<Uint8List> _generateOrderPdf() async {
    final pdf = pw.Document();

    final now = DateTime.now();
    final dateText = '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year}  '
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';

    final baseFont = await PdfGoogleFonts.robotoRegular();
    final boldFont = await PdfGoogleFonts.robotoBold();

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          margin: const pw.EdgeInsets.all(24),
          theme: pw.ThemeData.withFont(base: baseFont, bold: boldFont),
        ),
        build: (context) => [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: PdfColors.amber50,
              borderRadius: pw.BorderRadius.circular(12),
              border: pw.Border.all(color: PdfColors.amber100),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('PAYMENT RECEIPT (PENDING VERIFICATION)',
                    style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.amber900)),
                pw.SizedBox(height: 10),
                pw.Text('Order ID: $orderId'),
                pw.Text('Date: $dateText'),
                pw.Text('Payment: UPI QR ($_upiId)'),
                pw.Text('Status: Pending Verification'),
                pw.SizedBox(height: 6),
                pw.Text(
                  'This receipt confirms your payment was submitted, not yet verified by the seller.',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 22),
          pw.Text('Purchased Items',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.7),
            columnWidths: const {
              0: pw.FixedColumnWidth(28),
              1: pw.FlexColumnWidth(4),
              2: pw.FlexColumnWidth(2),
              3: pw.FlexColumnWidth(1.3),
              4: pw.FlexColumnWidth(2),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  _pdfCell('#', isHeader: true),
                  _pdfCell('Product', isHeader: true),
                  _pdfCell('Price', isHeader: true),
                  _pdfCell('Qty', isHeader: true),
                  _pdfCell('Subtotal', isHeader: true),
                ],
              ),
              ...List.generate(items.length, (index) {
                final item = items[index];
                final subtotal = item.price * item.quantity;
                return pw.TableRow(children: [
                  _pdfCell('${index + 1}'),
                  _pdfCell(item.title),
                  _pdfCell('Rs ${item.price.toStringAsFixed(2)}'),
                  _pdfCell('${item.quantity}'),
                  _pdfCell('Rs ${subtotal.toStringAsFixed(2)}'),
                ]);
              }),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              width: 230,
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(8)),
              child: pw.Column(children: [
                _pdfSummaryRow('Total Items', '$totalItems'),
                pw.SizedBox(height: 8),
                _pdfSummaryRow('Subtotal', 'Rs ${subTotal.toStringAsFixed(2)}',
                    bold: false),
                _pdfSummaryRow('Shipping', 'Rs ${subTotal < 500 ? 40 : 0}',
                    bold: false),
                _pdfSummaryRow(
                    'Grand Total', 'Rs ${grandTotal.toStringAsFixed(2)}',
                    bold: true),
              ]),
            ),
          ),
          pw.SizedBox(height: 30),
          pw.Divider(),
          pw.SizedBox(height: 8),
          pw.Text(
              'Thank you. You will be notified once the seller verifies your payment.',
              style: const pw.TextStyle(fontSize: 12)),
        ],
      ),
    );

    return pdf.save();
  }

  pw.Widget _pdfCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text,
          style: pw.TextStyle(
              fontSize: 10,
              fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal)),
    );
  }

  pw.Widget _pdfSummaryRow(String label, String value, {bool bold = false}) {
    final style = pw.TextStyle(
        fontSize: bold ? 13 : 11,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal);
    return pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: style),
          pw.Text(value, style: style),
        ]);
  }

  Future<void> _previewPdf(Uint8List pdfBytes) async {
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PdfPreviewScreen(pdfBytes: pdfBytes, orderId: orderId),
      ),
    );
  }

  Future<void> _printOrSharePdf(Uint8List pdfBytes) async {
    await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes, name: 'order_$orderId.pdf');
  }

  void _openTracking() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderTrackingScreen(orderId: orderId),
      ),
    );
  }

  /// Honest post-payment popup: the buyer SUBMITTED a payment claim, it is
  /// NOT yet confirmed. They can track real-time status from here.
  Future<void> _showSubmittedPopup() async {
    final pdfBytes = await _generateOrderPdf();
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                      color: OrderStatus.pending.bgColor, shape: BoxShape.circle),
                  child: Icon(OrderStatus.pending.icon,
                      size: 40, color: OrderStatus.pending.color),
                ),
                const SizedBox(height: 16),
                const Text('Payment Submitted',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  'We\'ve recorded your payment claim. The seller will verify it shortly and your order status will update automatically.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(children: [
                    _summaryTile('Order ID', orderId),
                    const SizedBox(height: 10),
                    _summaryTile('Items', '$totalItems'),
                    const SizedBox(height: 10),
                    _summaryTile('Amount', '₹${grandTotal.toStringAsFixed(2)}',
                        isBold: true),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Status',
                            style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w500)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: OrderStatus.pending.bgColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: OrderStatus.pending.color
                                    .withOpacity(0.3)),
                          ),
                          child: Text(OrderStatus.pending.shortLabel,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: OrderStatus.pending.color)),
                        ),
                      ],
                    ),
                  ]),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _openTracking();
                    },
                    icon: const Icon(Icons.track_changes_rounded),
                    label: const Text('Track Order Status'),
                    style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () async => await _printOrSharePdf(pdfBytes),
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Download Receipt'),
                    style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.pop(context);
                    },
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _summaryTile(String title, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500)),
        Flexible(
          child: Text(value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.w600)),
        ),
      ],
    );
  }

  Future<void> _openPdfOptions() async {
    final pdfBytes = await _generateOrderPdf();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
            child: Wrap(runSpacing: 8, children: [
              const ListTile(
                contentPadding: EdgeInsets.zero,
                title:
                    Text('Order PDF', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                subtitle: Text('Choose an action'),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.visibility_outlined),
                  title: const Text('Preview PDF'),
                  onTap: () async {
                    Navigator.pop(context);
                    await _previewPdf(pdfBytes);
                  },
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.print_outlined),
                  title: const Text('Print PDF'),
                  onTap: () async {
                    Navigator.pop(context);
                    await Printing.layoutPdf(
                        onLayout: (format) async => pdfBytes,
                        name: 'order_$orderId.pdf');
                  },
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Download / Save PDF'),
                  onTap: () async {
                    Navigator.pop(context);
                    await Printing.sharePdf(
                        bytes: pdfBytes, filename: 'order_$orderId.pdf');
                  },
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.track_changes_outlined),
                  title: const Text('Track Order Status'),
                  onTap: () {
                    Navigator.pop(context);
                    _openTracking();
                  },
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  // ── Item Card & Price Row (unchanged) ────────────────────────────────────

  Widget buildItemCard(ProductModel product, int index) {
    final subtotal = product.price * product.quantity;
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                product.image,
                width: 85,
                height: 85,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                    width: 85,
                    height: 85,
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.image_not_supported)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('₹${product.price.toStringAsFixed(2)} each',
                      style: TextStyle(color: Colors.grey.shade700)),
                  const SizedBox(height: 6),
                  Text('Subtotal: ₹${subtotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Column(children: [
              IconButton(
                  onPressed: () => increaseQuantity(index),
                  icon: const Icon(Icons.add_circle_outline)),
              Text('${product.quantity}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              IconButton(
                  onPressed: () => decreaseQuantity(index),
                  icon: const Icon(Icons.remove_circle_outline)),
              IconButton(
                  onPressed: () => removeItem(index),
                  icon: const Icon(Icons.delete_outline, color: Colors.red)),
            ]),
          ],
        ),
      ),
    );
  }

  Widget buildPriceRow(String title, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: bold ? 18 : 15, fontWeight: bold ? FontWeight.bold : FontWeight.w500)),
          Text(value,
              style: TextStyle(
                  fontSize: bold ? 18 : 15, fontWeight: bold ? FontWeight.bold : FontWeight.w500)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalItems = items.fold<int>(0, (sum, item) => sum + item.quantity);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        centerTitle: true,
        actions: [
          if (items.isNotEmpty)
            IconButton(
              onPressed: _openPdfOptions,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: 'Order PDF',
            ),
        ],
      ),
      body: items.isEmpty
          ? const Center(
              child: Text('No products available', style: TextStyle(fontSize: 16)))
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: Colors.blue.shade50, borderRadius: BorderRadius.circular(14)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Order Details',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text('Order ID: $orderId', style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) => buildItemCard(items[index], index),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: Colors.grey.shade100, borderRadius: BorderRadius.circular(14)),
                  child: Column(children: [
                    buildPriceRow('Total Items', '$totalItems'),
                    buildPriceRow('Subtotal', '₹${subTotal.toStringAsFixed(2)}'),
                    buildPriceRow('Shipping Charges', '₹${subTotal < 500 ? 40 : 0}'),
                    buildPriceRow('Grand Total', '₹${grandTotal.toStringAsFixed(2)}', bold: true),
                  ]),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: isPaying ? null : onPayNow,
                    style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: isPaying
                        ? const SizedBox(
                            width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text('Pay ₹${grandTotal.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 16)),
                  ),
                ),
              ]),
            ),
    );
  }
}

// ─── UPI QR Dialog ───────────────────────────────────────────────────────────

class _UpiQrDialog extends StatefulWidget {
  final String upiUrl;
  final double amount;
  final String upiId;
  final VoidCallback onPaid;
  final VoidCallback onCancel;

  const _UpiQrDialog({
    required this.upiUrl,
    required this.amount,
    required this.upiId,
    required this.onPaid,
    required this.onCancel,
  });

  @override
  State<_UpiQrDialog> createState() => _UpiQrDialogState();
}

class _UpiQrDialogState extends State<_UpiQrDialog> {
  bool _confirming = false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.qr_code_2_rounded, color: Colors.blue.shade700, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Scan & Pay',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      Text('Use any UPI app to scan',
                          style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Text(
                '₹${widget.amount.toStringAsFixed(2)}',
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w800, color: Colors.green.shade700),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 4))
                ],
              ),
              child: QrImageView(
                data: widget.upiUrl,
                version: QrVersions.auto,
                size: 200,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.account_balance_wallet_outlined, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 6),
                  Text(widget.upiId,
                      style: TextStyle(
                          fontSize: 13, color: Colors.grey.shade700, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _appChip('GPay'),
                _appChip('PhonePe'),
                _appChip('Paytm'),
                _appChip('BHIM'),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.amber.shade700),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'After paying, tap "I\'ve Paid" below. The seller will verify your payment and you\'ll see live status updates.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _confirming
                    ? null
                    : () async {
                        setState(() => _confirming = true);
                        await Future.delayed(const Duration(milliseconds: 600));
                        widget.onPaid();
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _confirming
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text("I've Paid - Submit for Verification",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: TextButton(
                onPressed: widget.onCancel,
                child: Text('Cancel', style: TextStyle(color: Colors.grey.shade600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _appChip(String label) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
    );
  }
}

// ─── PDF Preview Screen (unchanged) ──────────────────────────────────────────

class PdfPreviewScreen extends StatelessWidget {
  final Uint8List pdfBytes;
  final String orderId;

  const PdfPreviewScreen({
    super.key,
    required this.pdfBytes,
    required this.orderId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order PDF - $orderId')),
      body: PdfPreview(
        build: (format) async => pdfBytes,
        allowPrinting: true,
        allowSharing: true,
        canChangePageFormat: false,
        canDebug: false,
        pdfFileName: 'order_$orderId.pdf',
      ),
    );
  }
}