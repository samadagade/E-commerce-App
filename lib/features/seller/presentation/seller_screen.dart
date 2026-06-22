import 'package:ecommerce/features/product/domain/entity/product_model.dart';
import 'package:ecommerce/features/seller/data/product_remote_data_source.dart';
import 'package:ecommerce/features/seller/data/seller_remote_data_source.dart';
import 'package:ecommerce/features/seller/presentation/add_prodcut.dart';
import 'package:ecommerce/features/seller/presentation/add_seller.dart';
import 'package:ecommerce/features/seller/presentation/admin_order.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SellerDashboardScreen extends StatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  final ProductRemoteDataSource productRemote = ProductRemoteDataSourceImpl();
  final SellerRemoteDataSource sellerRemote = SellerRemoteDataSourceImpl();


  late final String sellerId;
  bool? isSellerCreated;

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // If not logged in, go home/login safely
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, "/login", (r) => false);
      });
      return;
    }

    sellerId = user.uid;
    _checkSeller();
  }

  Future<void> _checkSeller() async {
    final exists = await sellerRemote.sellerProfileExists(sellerId);
    if (!mounted) return;
    setState(() => isSellerCreated = exists);
  }

  Future<void> _openAddSeller() async {
    final ok = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddSellerScreen()),
    );

    if (ok == true) _checkSeller();
  }

  Future<void> _openAddProduct([ProductModel? product]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddProductScreen(product: product)),
    );
  }

  void _openOrders() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminOrdersScreen()),
    );
  }

  void _goHome() {
    Navigator.pushNamedAndRemoveUntil(context, "/home", (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Seller Dashboard"),
        actions: [
          if (isSellerCreated == true)
            IconButton(
              icon: const Icon(Icons.receipt_long_outlined),
              tooltip: 'Orders',
              onPressed: _openOrders,
            ),
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: (){
              return _goHome();}
          )
        ],
      ),

      floatingActionButton: (isSellerCreated == true)
          ? FloatingActionButton(
              onPressed: () => _openAddProduct(),
              child: const Icon(Icons.add),
            )
          : null,

      body: isSellerCreated == null
          ? const Center(child: CircularProgressIndicator())
          : (isSellerCreated == false)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.store, size: 80),
                        const SizedBox(height: 12),
                        const Text(
                          "You don’t have a seller profile yet.",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _openAddSeller,
                            child: const Text("Create Seller Profile"),
                          ),
                        )
                      ],
                    ),
                  ),
                )
              : StreamBuilder<List<ProductModel>>(
                  stream: productRemote.getProductsBySeller(sellerId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text("Error: ${snapshot.error}"));
                    }

                    final products = snapshot.data ?? [];

                    if (products.isEmpty) {
                      return const Center(
                        child: Text(
                          "No products yet.\nTap + to add your first product!",
                          textAlign: TextAlign.center,
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: products.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final p = products[i];

                        return Card(
                          elevation: 2,
                          child: ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.network(
                                p.image,
                                width: 55,
                                height: 55,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.image_not_supported),
                              ),
                            ),
                            title: Text(
                              p.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text("₹ ${p.price}  ⭐ ${p.rate}"),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) async {
                                if (p.docId == null) return;

                                if (value == "edit") {
                                  await _openAddProduct(p); // ✅ EDIT MODE
                                  return;
                                }

                                if (value == "fav") {
                                  await productRemote.updateProduct(
                                    p.docId!,
                                    p.copyWith(isFavorite: !p.isFavorite),
                                  );
                                  return;
                                }

                                if (value == "delete") {
                                  await productRemote.deleteProduct(p.docId!);
                                  return;
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: "edit",
                                  child: Text("Edit"),
                                ),
                                PopupMenuItem(
                                  value: "fav",
                                  child: Text(
                                    p.isFavorite
                                        ? "Remove Favorite"
                                        : "Mark Favorite",
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: "delete",
                                  child: Text("Delete"),
                                ),
                              ],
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