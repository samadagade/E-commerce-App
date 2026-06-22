// import 'package:cloud_firestore/cloud_firestore.dart';

// class ProductModel {
//   final int id;
//   final String title;
//   final double price;
//   final String description;
//   final String image;
//   final double rate;
//   bool isFavorite;

//   /// Firebase-only fields (won’t affect UI)
//   final String? sellerId;
//   final String? docId; // Firestore document id

//   ProductModel({
//     required this.id,
//     required this.title,
//     required this.price,
//     required this.description,
//     required this.image,
//     required this.rate,
//     this.isFavorite = false,
//     this.sellerId,
//     this.docId,
//   });

//   /// For dummy API / normal JSON
//   factory ProductModel.fromJson(Map<String, dynamic> json) {
//     return ProductModel(
//       id: json['id'],
//       title: json['title'],
//       price: (json['price'] as num).toDouble(),
//       description: json['description'],
//       image: json['thumbnail'],
//       rate: (json['rating'] as num).toDouble(),
//       isFavorite: json['isFavorite'] ?? false,
//       sellerId: json['sellerId'],
//     );
//   }

//   /// From Firestore
//   factory ProductModel.fromFirestore(DocumentSnapshot doc) {
//     final data = doc.data() as Map<String, dynamic>;
//     return ProductModel(
//       docId: doc.id,
//       id: (data['id'] ?? 0) as int,
//       title: data['title'] ?? '',
//       price: (data['price'] as num).toDouble(),
//       description: data['description'] ?? '',
//       image: data['thumbnail'] ?? '', // keep your key: thumbnail
//       rate:
//           (data['rating'] as num?)?.toDouble() ?? 0.0, // keep your key: rating
//       isFavorite: data['isFavorite'] ?? false,
//       sellerId: data['sellerId'],
//     );
//   }

//   /// To Firestore
//   Map<String, dynamic> toFirestore() {
//     return {
//       'id': id,
//       'title': title,
//       'price': price,
//       'description': description,
//       'thumbnail': image, // keep your key: thumbnail
//       'rating': rate, // keep your key: rating
//       'isFavorite': isFavorite,
//       'sellerId': sellerId,
//       'createdAt': FieldValue.serverTimestamp(),
//       'updatedAt': FieldValue.serverTimestamp(),
//     };
//   }

//   /// Your old JSON output (optional)
//   Map<String, dynamic> toJson() {
//     return {
//       'id': id,
//       'title': title,
//       'price': price,
//       'description': description,
//       'thumbnail': image,
//       'rating': rate,
//       'isFavorite': isFavorite,
//       'sellerId': sellerId,
//     };
//   }

//   ProductModel copyWith({
//     int? id,
//     String? title,
//     double? price,
//     String? description,
//     String? image,
//     double? rate,
//     bool? isFavorite,
//     String? sellerId,
//     String? docId,
//   }) {
//     return ProductModel(
//       id: id ?? this.id,
//       title: title ?? this.title,
//       price: price ?? this.price,
//       description: description ?? this.description,
//       image: image ?? this.image,
//       rate: rate ?? this.rate,
//       isFavorite: isFavorite ?? this.isFavorite,
//       sellerId: sellerId ?? this.sellerId,
//       docId: docId ?? this.docId,
//     );
//   }
// }

import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final int id;
  final String title;
  final double price;
  final String description;
  final String image;
  final double rate;

  // ✅ REQUIRED quantity
  final int quantity;

  bool isFavorite;

  /// Firebase-only fields (won’t affect UI)
  final String? sellerId;
  final String? docId; // Firestore document id

  ProductModel({
    required this.id,
    required this.title,
    required this.price,
    required this.description,
    required this.image,
    required this.rate,
    required this.quantity, // ✅ required
    this.isFavorite = false,
    this.sellerId,
    this.docId,
  });

  static List<ProductModel> mapToProductList(List<dynamic> cartData) {
    return cartData.map((item) {
      final details = item['productDetails'];

      return ProductModel(
        id: details['id'],
        title: details['title'] ?? '',
        price: (details['price'] as num).toDouble(),
        description: details['description'] ?? '',
        image: details['image'] ?? '',
        rate: (details['rating'] ?? 0).toDouble(),
        quantity: item['quantity'] ?? 1,
      );
    }).toList();
  }

  /// For dummy API / normal JSON
  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'],
      title: json['title'],
      price: (json['price'] as num).toDouble(),
      description: json['description'],
      image: json['thumbnail'],
      rate: (json['rating'] as num).toDouble(),
      quantity: (json['quantity'] ?? 0) as int, // ✅ required
      isFavorite: json['isFavorite'] ?? false,
      sellerId: json['sellerId'],
    );
  }

  /// From Firestore
  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProductModel(
      docId: doc.id,
      id: (data['id'] ?? 0) as int,
      title: data['title'] ?? '',
      price: (data['price'] as num).toDouble(),
      description: data['description'] ?? '',
      image: data['thumbnail'] ?? '', // keep your key: thumbnail
      rate: (data['rating'] as num?)?.toDouble() ?? 0.0, // keep key: rating
      quantity: (data['quantity'] ?? 0) as int, // ✅ required
      isFavorite: data['isFavorite'] ?? false,
      sellerId: data['sellerId'],
    );
  }

  /// To Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'price': price,
      'description': description,
      'thumbnail': image, // keep your key: thumbnail
      'rating': rate, // keep your key: rating
      'quantity': quantity, // ✅ required
      'isFavorite': isFavorite,
      'sellerId': sellerId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// JSON output (optional)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'price': price,
      'description': description,
      'thumbnail': image,
      'rating': rate,
      'quantity': quantity, // ✅ required
      'isFavorite': isFavorite,
      'sellerId': sellerId,
    };
  }

  ProductModel copyWith({
    int? id,
    String? title,
    double? price,
    String? description,
    String? image,
    double? rate,
    int? quantity, // ✅ add
    bool? isFavorite,
    String? sellerId,
    String? docId,
  }) {
    return ProductModel(
      id: id ?? this.id,
      title: title ?? this.title,
      price: price ?? this.price,
      description: description ?? this.description,
      image: image ?? this.image,
      rate: rate ?? this.rate,
      quantity: quantity ?? this.quantity, // ✅ required
      isFavorite: isFavorite ?? this.isFavorite,
      sellerId: sellerId ?? this.sellerId,
      docId: docId ?? this.docId,
    );
  }
}
