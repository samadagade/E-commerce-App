import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> createSellerProfile({
  required String name,
  required String shopName,
  required String phone,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) throw Exception("Not logged in");

  final sellerDoc =
      FirebaseFirestore.instance.collection("sellers").doc(user.uid);

  await sellerDoc.set({
    "name": name,
    "email": user.email,
    "phone": phone,
    "shopName": shopName,
    "createdAt": FieldValue.serverTimestamp(),
  });
}
