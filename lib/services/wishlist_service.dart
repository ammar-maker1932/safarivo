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
  final Map<String, String> _documentIdsByTourKey = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _wishlistSubscription;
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
    final keepCurrentItems = _userId != null && _userId == user?.uid;
    _userId = user?.uid;
    if (!keepCurrentItems) {
      _items.clear();
      _documentIdsByTourKey.clear();
    }
    _loadError = null;
    _isLoading = user != null;
    notifyListeners();

    await _wishlistSubscription?.cancel();
    if (generation != _loadGeneration) return;

    if (user == null) return;

    try {
      final collection = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('wishlist');
      _wishlistSubscription = collection.snapshots().listen(
        (snapshot) {
          if (generation != _loadGeneration ||
              FirebaseAuth.instance.currentUser?.uid != user.uid) {
            return;
          }
          _replaceItems(snapshot.docs);
          _isLoading = false;
          _loadError = null;
          notifyListeners();
        },
        onError: (Object error) {
          if (generation != _loadGeneration) return;
          _loadError = _wishlistError(error);
          _isLoading = false;
          notifyListeners();
        },
      );
      final snapshot = await collection.get().timeout(
        const Duration(seconds: 8),
      );
      if (generation != _loadGeneration ||
          FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }
      _replaceItems(snapshot.docs);
    } catch (error) {
      if (generation == _loadGeneration) {
        _loadError = _wishlistError(error);
      }
    } finally {
      if (generation == _loadGeneration) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  String _wishlistError(Object error) {
    if (error is TimeoutException) {
      return 'Firebase is not responding. Check the phone’s internet connection and try again.';
    }
    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'Firebase blocked access to saved trips. Check the Firestore rules for this signed-in account.';
    }
    if (error is FirebaseException && error.code == 'unavailable') {
      return 'Saved trips are temporarily offline. Check the phone’s internet connection and try again.';
    }
    return 'Saved trips could not be loaded. Please try again.';
  }

  void _replaceItems(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    _items.clear();
    _documentIdsByTourKey.clear();
    for (final doc in docs) {
      final data = doc.data();
      final rawTour = data['tour'] ?? data['tourData'] ?? data['package'];
      final Map raw;
      if (rawTour is Map) {
        raw = rawTour;
      } else {
        raw = Map<String, dynamic>.from(data)
          ..remove('savedAt')
          ..remove('createdAt');
      }
      final tour = <String, String>{
        for (final entry in raw.entries)
          if (entry.value != null) entry.key.toString(): entry.value.toString(),
      };
      if (tour.isEmpty) continue;
      tour.putIfAbsent('id', () => doc.id);
      final key = _keyFor(tour);
      if (_items.any((item) => _keyFor(item) == key)) continue;
      _items.add(tour);
      _documentIdsByTourKey[key] = doc.id;
    }
  }

  Future<void> toggleWishlist(Map<String, String> tour) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in to save trips to your account.');
    }
    if (_userId != user.uid) {
      _userId = user.uid;
      _items.clear();
      _documentIdsByTourKey.clear();
      unawaited(_loadForUser(user));
    }

    final key = _keyFor(tour);
    final reference = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .doc(key);

    if (isSaved(tour)) {
      final savedDocumentId = _documentIdsByTourKey[key] ?? key;
      final savedTour = _items.firstWhere((item) => _keyFor(item) == key);
      _items.removeWhere((item) => _keyFor(item) == key);
      _documentIdsByTourKey.remove(key);
      notifyListeners();
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('wishlist')
            .doc(savedDocumentId)
            .delete();
      } catch (_) {
        _items.add(savedTour);
        _documentIdsByTourKey[key] = savedDocumentId;
        notifyListeners();
        rethrow;
      }
    } else {
      final savedTour = Map<String, String>.from(tour);
      _items.add(savedTour);
      _documentIdsByTourKey[key] = key;
      notifyListeners();
      try {
        await reference.set({
          'tour': savedTour,
          'savedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        _items.removeWhere((item) => _keyFor(item) == key);
        _documentIdsByTourKey.remove(key);
        notifyListeners();
        rethrow;
      }
    }
    notifyListeners();
  }

  Future<void> removeTour(Map<String, String> tour) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to manage saved trips.');
    final key = _keyFor(tour);
    final documentId = _documentIdsByTourKey[key] ?? key;
    final removedTour = _items.firstWhere(
      (item) => _keyFor(item) == key,
      orElse: () => tour,
    );
    _items.removeWhere((item) => _keyFor(item) == key);
    _documentIdsByTourKey.remove(key);
    notifyListeners();
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('wishlist')
          .doc(documentId)
          .delete();
    } catch (_) {
      _items.add(removedTour);
      _documentIdsByTourKey[key] = documentId;
      notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    _wishlistSubscription?.cancel();
    super.dispose();
  }
}
