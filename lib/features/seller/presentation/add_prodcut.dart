// import 'package:ecommerce/features/product/domain/entity/product_model.dart';
// import 'package:ecommerce/features/seller/data/product_remote_data_source.dart';
// import 'package:flutter/material.dart';

// class AddProductScreen extends StatefulWidget {
//   final ProductModel? product; // if null => add, else => edit

//   const AddProductScreen({super.key, this.product});

//   @override
//   State<AddProductScreen> createState() => _AddProductScreenState();
// }

// class _AddProductScreenState extends State<AddProductScreen> {
//   final remote = ProductRemoteDataSourceImpl();

//   final titleC = TextEditingController();
//   final priceC = TextEditingController();
//   final descC = TextEditingController();
//   final imageC = TextEditingController();
//   final ratingC = TextEditingController(text: "4.0");

//   bool loading = false;
//   bool get isEdit => widget.product != null;

//   @override
//   void initState() {
//     super.initState();

//     if (isEdit) {
//       final p = widget.product!;
//       titleC.text = p.title;
//       priceC.text = p.price.toString();
//       descC.text = p.description;
//       imageC.text = p.image;
//       ratingC.text = p.rate.toString();
//     }
//   }

//   bool _isValidUrl(String url) {
//     final u = url.trim();
//     return u.startsWith("http://") || u.startsWith("https://");
//   }

//   double? _parseRating(String text) {
//     final r = double.tryParse(text.trim());
//     if (r == null) return null;
//     if (r < 0 || r > 5) return null;
//     return r;
//   }

//   Future<void> _saveOrUpdateProduct() async {
//     final title = titleC.text.trim();
//     final priceText = priceC.text.trim();
//     final desc = descC.text.trim();
//     final image = imageC.text.trim();
//     final ratingText = ratingC.text.trim();

//     if (title.isEmpty || priceText.isEmpty || image.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Title, Price, Image required")),
//       );
//       return;
//     }

//     if (!_isValidUrl(image)) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Please enter a valid image URL")),
//       );
//       return;
//     }

//     final price = double.tryParse(priceText);
//     if (price == null || price <= 0) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Please enter a valid price")),
//       );
//       return;
//     }

//     final rating = _parseRating(ratingText);
//     if (rating == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text("Rating must be between 0 and 5")),
//       );
//       return;
//     }

//     setState(() => loading = true);

//     try {
//       if (isEdit) {
//         final old = widget.product!;
//         if (old.docId == null) {
//           throw Exception("Product docId missing");
//         }

//         final updated = old.copyWith(
//           title: title,
//           price: price,
//           description: desc,
//           image: image,
//           rate: rating,
//         );

//         await remote.updateProduct(old.docId!, updated);
//       } else {
//         final newProduct = ProductModel(
//           id: DateTime.now().millisecondsSinceEpoch,
//           title: title,
//           price: price,
//           description: desc,
//           image: image,
//           rate: rating,
//         );

//         await remote.addProduct(newProduct);
//       }

//       if (!mounted) return;
//       Navigator.pop(context, true);
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Error: $e")),
//       );
//     } finally {
//       if (mounted) setState(() => loading = false);
//     }
//   }

//   @override
//   void dispose() {
//     titleC.dispose();
//     priceC.dispose();
//     descC.dispose();
//     imageC.dispose();
//     ratingC.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: Text(isEdit ? "Update Product" : "Add Product")),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           children: [
//             TextField(
//               controller: titleC,
//               decoration: const InputDecoration(
//                 labelText: "Title",
//                 border: OutlineInputBorder(),
//               ),
//             ),
//             const SizedBox(height: 12),

//             TextField(
//               controller: priceC,
//               decoration: const InputDecoration(
//                 labelText: "Price",
//                 border: OutlineInputBorder(),
//               ),
//               keyboardType: TextInputType.number,
//             ),
//             const SizedBox(height: 12),

//             TextField(
//               controller: descC,
//               maxLines: 3,
//               decoration: const InputDecoration(
//                 labelText: "Description",
//                 border: OutlineInputBorder(),
//               ),
//             ),
//             const SizedBox(height: 12),

//             TextField(
//               controller: imageC,
//               decoration: const InputDecoration(
//                 labelText: "Image URL (thumbnail)",
//                 helperText: "Must start with http:// or https://",
//                 border: OutlineInputBorder(),
//               ),
//             ),
//             const SizedBox(height: 12),

//             TextField(
//               controller: ratingC,
//               decoration: const InputDecoration(
//                 labelText: "Rating (0 - 5)",
//                 border: OutlineInputBorder(),
//               ),
//               keyboardType: TextInputType.number,
//               onChanged: (v) {
//                 // optional clamp so user can’t type >5
//                 final r = double.tryParse(v);
//                 if (r == null) return;
//                 if (r > 5) ratingC.text = "5";
//                 if (r < 0) ratingC.text = "0";
//                 ratingC.selection = TextSelection.fromPosition(
//                   TextPosition(offset: ratingC.text.length),
//                 );
//               },
//             ),
//             const SizedBox(height: 20),

//             SizedBox(
//               width: double.infinity,
//               height: 50,
//               child: ElevatedButton(
//                 onPressed: loading ? null : _saveOrUpdateProduct,
//                 child: loading
//                     ? const CircularProgressIndicator()
//                     : Text(isEdit ? "Update Product" : "Save Product"),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }





import 'package:ecommerce/features/product/domain/entity/product_model.dart';
import 'package:ecommerce/features/seller/data/product_remote_data_source.dart';
import 'package:flutter/material.dart';

class AddProductScreen extends StatefulWidget {
  final ProductModel? product; // if null => add, else => edit

  const AddProductScreen({super.key, this.product});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final remote = ProductRemoteDataSourceImpl();

  final titleC = TextEditingController();
  final priceC = TextEditingController();
  final descC = TextEditingController();
  final imageC = TextEditingController();
  final ratingC = TextEditingController(text: "4.0");
  final qtyC = TextEditingController(text: "1"); // ✅ NEW

  bool loading = false;
  bool get isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();

    if (isEdit) {
      final p = widget.product!;
      titleC.text = p.title;
      priceC.text = p.price.toString();
      descC.text = p.description;
      imageC.text = p.image;
      ratingC.text = p.rate.toString();

      // ✅ prefill quantity if edit
      qtyC.text = (p.quantity ?? 1).toString();
    }
  }

  bool _isValidUrl(String url) {
    final u = url.trim();
    return u.startsWith("http://") || u.startsWith("https://");
  }

  double? _parseRating(String text) {
    final r = double.tryParse(text.trim());
    if (r == null) return null;
    if (r < 0 || r > 5) return null;
    return r;
  }

  int? _parseQty(String text) {
    final q = int.tryParse(text.trim());
    if (q == null) return null;
    if (q <= 0) return null;
    return q;
  }

  Future<void> _saveOrUpdateProduct() async {
    final title = titleC.text.trim();
    final priceText = priceC.text.trim();
    final desc = descC.text.trim();
    final image = imageC.text.trim();
    final ratingText = ratingC.text.trim();
    final qtyText = qtyC.text.trim();

    if (title.isEmpty || priceText.isEmpty || image.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Title, Price, Image required")),
      );
      return;
    }

    if (!_isValidUrl(image)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid image URL")),
      );
      return;
    }

    final price = double.tryParse(priceText);
    if (price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid price")),
      );
      return;
    }

    final rating = _parseRating(ratingText);
    if (rating == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Rating must be between 0 and 5")),
      );
      return;
    }

    final qty = _parseQty(qtyText);
    if (qty == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Quantity must be >= 1")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      if (isEdit) {
        final old = widget.product!;
        if (old.docId == null) {
          throw Exception("Product docId missing");
        }

        final updated = old.copyWith(
          title: title,
          price: price,
          description: desc,
          image: image,
          rate: rating,
          quantity: qty, // ✅ NEW
        );

        await remote.updateProduct(old.docId!, updated);
      } else {
        final newProduct = ProductModel(
          id: DateTime.now().millisecondsSinceEpoch,
          title: title,
          price: price,
          description: desc,
          image: image,
          rate: rating,
          quantity: qty, // ✅ NEW
        );

        await remote.addProduct(newProduct);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    titleC.dispose();
    priceC.dispose();
    descC.dispose();
    imageC.dispose();
    ratingC.dispose();
    qtyC.dispose(); // ✅ NEW
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? "Update Product" : "Add Product")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: titleC,
              decoration: const InputDecoration(
                labelText: "Title",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: priceC,
              decoration: const InputDecoration(
                labelText: "Price",
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),

            TextField(
              controller: qtyC, // ✅ NEW
              decoration: const InputDecoration(
                labelText: "Quantity",
                helperText: "Stock available (must be >= 1)",
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),

            TextField(
              controller: descC,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: "Description",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: imageC,
              decoration: const InputDecoration(
                labelText: "Image URL (thumbnail)",
                helperText: "Must start with http:// or https://",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: ratingC,
              decoration: const InputDecoration(
                labelText: "Rating (0 - 5)",
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              onChanged: (v) {
                final r = double.tryParse(v);
                if (r == null) return;
                if (r > 5) ratingC.text = "5";
                if (r < 0) ratingC.text = "0";
                ratingC.selection = TextSelection.fromPosition(
                  TextPosition(offset: ratingC.text.length),
                );
              },
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: loading ? null : _saveOrUpdateProduct,
                child: loading
                    ? const CircularProgressIndicator()
                    : Text(isEdit ? "Update Product" : "Save Product"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
