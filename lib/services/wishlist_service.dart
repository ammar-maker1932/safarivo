import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WishlistService extends ChangeNotifier {
  WishlistService._() {
    FirebaseAuth.instance.authStateChanges().listen(_loadForUser);
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) _loadForUser(user);
  }

  static final WishlistService instance = WishlistService._();

  final List<Map<String, String>> _items = [];
  final Map<String, String> _documentIdsByTourKey = {};
  final Set<String> _locallyRemovedKeys = {};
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
    final identity = <String>[
      if (id?.isNotEmpty == true) id!,
      if (name?.isNotEmpty == true) name!,
    ].join('::');
    return Uri.encodeComponent(identity.isEmpty ? 'tour' : identity);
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
      _locallyRemovedKeys.clear();
    }
    _loadError = null;
    _isLoading = user != null;
    notifyListeners();

    await _wishlistSubscription?.cancel();
    if (generation != _loadGeneration) return;

    if (user == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      final preferences = await SharedPreferences.getInstance();
      if (generation != _loadGeneration ||
          FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }
      _locallyRemovedKeys
        ..clear()
        ..addAll(
          preferences.getStringList(_localDeletedKey(user.uid)) ?? const [],
        );
      final cachedTours = preferences.getString(_localToursKey(user.uid));
      if (cachedTours != null) {
        final decoded = jsonDecode(cachedTours);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is! Map) continue;
            final tour = item.map<String, String>(
              (key, value) => MapEntry('$key', '$value'),
            );
            final key = _keyFor(tour);
            if (!_locallyRemovedKeys.contains(key) &&
                !_items.any((saved) => _keyFor(saved) == key)) {
              _items.add(tour);
            }
          }
        }
      }
      _isLoading = _items.isEmpty;
      debugPrint('[Wishlist] Local entries loaded: ${_items.length}');
      notifyListeners();

      final collection = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('wishlist');
      try {
        final cacheSnapshot = await collection.get(
          const GetOptions(source: Source.cache),
        );
        if (generation == _loadGeneration) _mergeItems(cacheSnapshot.docs);
      } catch (_) {
        // Firestore may not have a local cache for this account yet.
      }
      _wishlistSubscription = collection.snapshots().listen(
        (snapshot) {
          if (generation != _loadGeneration ||
              FirebaseAuth.instance.currentUser?.uid != user.uid) {
            return;
          }
          _mergeItems(snapshot.docs);
          _isLoading = false;
          _loadError = null;
          notifyListeners();
          unawaited(_persistLocal(user.uid));
        },
        onError: (Object error) {
          if (generation != _loadGeneration) return;
          if (_items.isEmpty) _loadError = _wishlistError(error);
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
      _mergeItems(snapshot.docs);
      _loadError = null;
      unawaited(_persistLocal(user.uid));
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

  String _localToursKey(String uid) => 'safarivo_wishlist_$uid';

  String _localDeletedKey(String uid) => 'safarivo_wishlist_deleted_$uid';

  Future<void> _persistLocal(String uid) async {
    final savedItems = _items
        .map((item) => Map<String, String>.from(item))
        .toList();
    final deletedKeys = _locallyRemovedKeys.toList();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_localToursKey(uid), jsonEncode(savedItems));
    await preferences.setStringList(_localDeletedKey(uid), deletedKeys);
  }

  void _mergeItems(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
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
      if (_locallyRemovedKeys.contains(key)) continue;
      final existingIndex = _items.indexWhere((item) => _keyFor(item) == key);
      if (existingIndex >= 0) {
        _items[existingIndex] = {...tour, ..._items[existingIndex]};
      } else {
        _items.add(tour);
      }
      _documentIdsByTourKey[key] = doc.id;
    }
  }

  Future<void> toggleWishlist(Map<String, String> tour) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in to save trips to your account.');
    }
    if (_userId != user.uid) {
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
      final savedIndex = _items.indexWhere((item) => _keyFor(item) == key);
      if (savedIndex >= 0) _items.removeAt(savedIndex);
      _documentIdsByTourKey.remove(key);
      _locallyRemovedKeys.add(key);
      notifyListeners();
      await _persistLocal(user.uid);
      final delete = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('wishlist')
          .doc(savedDocumentId)
          .delete();
      unawaited(
        delete
            .then((_) async {
              _locallyRemovedKeys.remove(key);
              await _persistLocal(user.uid);
            })
            .catchError((Object _) {}),
      );
    } else {
      final savedTour = Map<String, String>.from(tour);
      _items.add(savedTour);
      _documentIdsByTourKey[key] = key;
      _locallyRemovedKeys.remove(key);
      notifyListeners();
      await _persistLocal(user.uid);
      unawaited(
        reference
            .set({'tour': savedTour, 'savedAt': FieldValue.serverTimestamp()})
            .catchError((Object _) {}),
      );
    }
  }

  Future<void> removeTour(Map<String, String> tour) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in to manage saved trips.');
    final key = _keyFor(tour);
    final documentId = _documentIdsByTourKey[key] ?? key;
    final savedIndex = _items.indexWhere((item) => _keyFor(item) == key);
    if (savedIndex >= 0) _items.removeAt(savedIndex);
    _documentIdsByTourKey.remove(key);
    _locallyRemovedKeys.add(key);
    notifyListeners();
    await _persistLocal(user.uid);
    final delete = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('wishlist')
        .doc(documentId)
        .delete();
    unawaited(
      delete
          .then((_) async {
            _locallyRemovedKeys.remove(key);
            await _persistLocal(user.uid);
          })
          .catchError((Object _) {}),
    );
  }

  @override
  void dispose() {
    _wishlistSubscription?.cancel();
    super.dispose();
  }
}
