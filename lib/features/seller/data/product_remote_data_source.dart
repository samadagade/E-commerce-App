// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:ecommerce/features/product/domain/entity/product_model.dart';
// import 'package:firebase_auth/firebase_auth.dart';

// abstract class ProductRemoteDataSource {
//   Future<String> addProduct(ProductModel product);
//   Future<void> updateProduct(String productDocId, ProductModel product);
//   Future<void> deleteProduct(String productDocId);

//   Stream<List<ProductModel>> getAllProducts();
//   Stream<List<ProductModel>> getProductsBySeller(String sellerId);

//   Future<ProductModel?> getProductById(String productDocId);
// }

// class ProductRemoteDataSourceImpl implements ProductRemoteDataSource {
//   final FirebaseFirestore _firestore;
//   final FirebaseAuth _auth;

//   ProductRemoteDataSourceImpl({
//     FirebaseFirestore? firestore,
//     FirebaseAuth? auth,
//   })  : _firestore = firestore ?? FirebaseFirestore.instance,
//         _auth = auth ?? FirebaseAuth.instance;

//   User get _user {
//     final u = _auth.currentUser;
//     if (u == null) throw Exception("Login required");
//     return u;
//   }

//   CollectionReference<Map<String, dynamic>> get _productsCol =>
//       _firestore.collection('products');

//   @override
//   Future<String> addProduct(ProductModel product) async {
//     final data = product.copyWith(sellerId: _user.uid).toFirestore();
//     final doc = await _productsCol.add(data);
//     return doc.id;
//   }

//   @override
//   Future<void> updateProduct(String productDocId, ProductModel product) async {
//     final docRef = _productsCol.doc(productDocId);
//     final existing = await docRef.get();

//     if (!existing.exists) throw Exception("Product not found");

//     final existingData = existing.data()!;
//     if (existingData['sellerId'] != _user.uid) {
//       throw Exception("Not allowed to update this product");
//     }

//     final updateData = product.copyWith(sellerId: _user.uid).toFirestore()
//       ..remove('createdAt');

//     updateData['updatedAt'] = FieldValue.serverTimestamp();

//     await docRef.update(updateData);
//   }

//   @override
//   Future<void> deleteProduct(String productDocId) async {
//     final docRef = _productsCol.doc(productDocId);
//     final existing = await docRef.get();

//     if (!existing.exists) throw Exception("Product not found");

//     final existingData = existing.data()!;
//     if (existingData['sellerId'] != _user.uid) {
//       throw Exception("Not allowed to delete this product");
//     }

//     await docRef.delete();
//   }

//   @override
//   Stream<List<ProductModel>> getAllProducts() {
//     return _productsCol
//         .orderBy("createdAt", descending: true)
//         .snapshots()
//         .map((snap) =>
//             snap.docs.map((d) => ProductModel.fromFirestore(d)).toList());
//   }

//   @override
//   Stream<List<ProductModel>> getProductsBySeller(String sellerId) {
//     return _productsCol
//         .where("sellerId", isEqualTo: sellerId)
//         .orderBy("createdAt", descending: true)
//         .snapshots()
//         .map((snap) =>
//             snap.docs.map((d) => ProductModel.fromFirestore(d)).toList());
//   }

//   @override
//   Future<ProductModel?> getProductById(String productDocId) async {
//     final doc = await _productsCol.doc(productDocId).get();
//     if (!doc.exists) return null;
//     return ProductModel.fromFirestore(doc);
//   }
// }





import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ecommerce/features/product/domain/entity/product_model.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract class ProductRemoteDataSource {
  Future<String> addProduct(ProductModel product);
  Future<void> updateProduct(String productDocId, ProductModel product);
  Future<void> deleteProduct(String productDocId);

  Stream<List<ProductModel>> getAllProducts();
  Stream<List<ProductModel>> getProductsBySeller(String sellerId);

  Future<ProductModel?> getProductById(String productDocId);
}

class ProductRemoteDataSourceImpl implements ProductRemoteDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ProductRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  User get _user {
    final u = _auth.currentUser;
    if (u == null) throw Exception("Login required");
    return u;
  }

  CollectionReference<Map<String, dynamic>> get _productsCol =>
      _firestore.collection('products');

  @override
  Future<String> addProduct(ProductModel product) async {
    final data = product.copyWith(sellerId: _user.uid).toFirestore();
    final doc = await _productsCol.add(data);
    return doc.id;
  }

  @override
  Future<void> updateProduct(String productDocId, ProductModel product) async {
    final docRef = _productsCol.doc(productDocId);
    final existing = await docRef.get();

    if (!existing.exists) throw Exception("Product not found");

    final existingData = existing.data()!;
    if (existingData['sellerId'] != _user.uid) {
      throw Exception("Not allowed to update this product");
    }

    final updateData = product.copyWith(sellerId: _user.uid).toFirestore()
      ..remove('createdAt');

    updateData['updatedAt'] = FieldValue.serverTimestamp();
    await docRef.update(updateData);
  }

  @override
  Future<void> deleteProduct(String productDocId) async {
    final docRef = _productsCol.doc(productDocId);
    final existing = await docRef.get();

    if (!existing.exists) throw Exception("Product not found");

    final existingData = existing.data()!;
    if (existingData['sellerId'] != _user.uid) {
      throw Exception("Not allowed to delete this product");
    }

    await docRef.delete();
  }

  /// orderBy alone is fine (no manual index needed)
  @override
  Stream<List<ProductModel>> getAllProducts() {
    return _productsCol
        .orderBy("createdAt", descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => ProductModel.fromFirestore(d)).toList());
  }

  /// ✅ FIXED: removed orderBy so NO composite index is required
  @override
  Stream<List<ProductModel>> getProductsBySeller(String sellerId) {
    return _productsCol
        .where("sellerId", isEqualTo: sellerId)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => ProductModel.fromFirestore(d)).toList());
  }

  @override
  Future<ProductModel?> getProductById(String productDocId) async {
    final doc = await _productsCol.doc(productDocId).get();
    if (!doc.exists) return null;
    return ProductModel.fromFirestore(doc);
  }
}
