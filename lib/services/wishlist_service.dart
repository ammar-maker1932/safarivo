import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class WishlistService extends ChangeNotifier {
  WishlistService._() {
    load();
  }

  static final WishlistService instance = WishlistService._();

  final List<Map<String, String>> _items = [];

  List<Map<String, String>> get items => List.unmodifiable(_items);

  bool isSaved(Map<String, String> tour) {
    return _items.any((item) => item['name'] == tour['name']);
  }

  Future<void> load() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('wishlist')
          .get();
      _items
        ..clear()
        ..addAll(
          snapshot.docs.map(
            (doc) => Map<String, String>.from(
              (doc.data()['tour'] as Map).map(
                (key, value) => MapEntry('$key', '$value'),
              ),
            ),
          ),
        );
      notifyListeners();
    } catch (_) {}
  }

  Future<void> toggleWishlist(Map<String, String> tour) async {
    final user = FirebaseAuth.instance.currentUser;
    final key = tour['id'] ?? tour['name'] ?? 'tour';
    if (isSaved(tour)) {
      _items.removeWhere((item) => item['name'] == tour['name']);
      if (user != null) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('wishlist')
              .doc(key)
              .delete();
        } catch (_) {}
      }
    } else {
      _items.add(Map<String, String>.from(tour));
      if (user != null) {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('wishlist')
              .doc(key)
              .set({'tour': tour});
        } catch (_) {}
      }
    }

    notifyListeners();
  }

  Future<void> removeTour(Map<String, String> tour) async {
    _items.removeWhere((item) => item['name'] == tour['name']);
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('wishlist')
            .doc(tour['id'] ?? tour['name'])
            .delete();
      } catch (_) {}
    }
    notifyListeners();
  }
}
