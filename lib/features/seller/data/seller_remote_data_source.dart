import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract class SellerRemoteDataSource {
  Future<void> createSellerProfile({
    required String name,
    required String shopName,
    required String phone,
  });

  Future<bool> sellerProfileExists(String sellerId);

  Future<Map<String, dynamic>> getSellerProfile(String sellerId);
}

class SellerRemoteDataSourceImpl implements SellerRemoteDataSource {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _sellers =>
      _firestore.collection("sellers");

  User get _user {
    final u = _auth.currentUser;
    if (u == null) throw Exception("Login required");
    return u;
  }

  @override
  Future<void> createSellerProfile({
    required String name,
    required String shopName,
    required String phone,
  }) async {
    await _sellers.doc(_user.uid).set({
      "sellerId": _user.uid,
      "name": name,
      "shopName": shopName,
      "phone": phone,
      "email": _user.email,
      "createdAt": FieldValue.serverTimestamp(),
      "updatedAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<bool> sellerProfileExists(String sellerId) async {
    final doc = await _sellers.doc(sellerId).get();
    return doc.exists;
  }

  @override
  Future<Map<String, dynamic>> getSellerProfile(String sellerId) async {
    final doc = await _sellers.doc(sellerId).get();
    if (!doc.exists) throw Exception("Seller not found");
    return {"id": doc.id, ...doc.data()!};
  }
}
