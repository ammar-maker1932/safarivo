import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class WishlistService extends ChangeNotifier {
  WishlistService._() {
    FirebaseAuth.instance.authStateChanges().listen(_loadForUser);
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) _loadForUser(user);
  }

  static final WishlistService instance = WishlistService._();

  final List<Map<String, String>> _items = [];
  String? _userId;
  int _loadGeneration = 0;
  bool _isLoading = false;
  String? _loadError;

  List<Map<String, String>> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  String? get loadError => _loadError;

  String _keyFor(Map<String, String> tour) {
    final id = tour['id']?.trim();
    final name = tour['name']?.trim();
    final value = (id?.isNotEmpty == true ? id : name) ?? 'tour';
    return Uri.encodeComponent(value);
  }

  bool isSaved(Map<String, String> tour) =>
      _items.any((item) => _keyFor(item) == _keyFor(tour));

  Future<void> load() => _loadForUser(FirebaseAuth.instance.currentUser);

  Future<void> _loadForUser(User? user) async {
    final generation = ++_loadGeneration;
    _userId = user?.uid;
    _items.clear();
    _loadError = null;
    _isLoading = user != null;
    notifyListeners();

    if (user == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('wishlist')
          .get();
      if (generation != _loadGeneration ||
          FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }

      for (final doc in snapshot.docs) {
        final rawTour = doc.data()['tour'];
        if (rawTour is! Map) continue;
        final tour = rawTour.map((key, value) => MapEntry('$key', '$value'));
        _items.add(Map<String, String>.from(tour));
      }
    } catch (_) {
      if (generation == _loadGeneration) {
        _loadError = 'Saved trips could not be loaded. Check your connection and try again.';
      }
    } finally {
      if (generation == _loadGeneration) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> toggleWishlist(Map<String, String> tour) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in to save trips to your account.');
    }
    if (_userId != user.uid || _isLoading) await _loadForUser(user);

    final key = _keyFor(tour);
    final reference = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .doc(key);

    if (isSaved(tour)) {
      await reference.delete();
      _items.removeWhere((item) => _keyFor(item) == key);
    } else {
      final savedTour = Map<String, String>.from(tour);
      await reference.set({
        'tour': savedTour,
        'savedAt': FieldValue.serverTimestamp(),
      });
      _items.add(savedTour);
    }
    notifyListeners();
  }

  Future<void> removeTour(Map<String, String> tour) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to manage saved trips.');
    final key = _keyFor(tour);
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .doc(key)
        .delete();
    _items.removeWhere((item) => _keyFor(item) == key);
    notifyListeners();
  }
}
