import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/tour_data.dart';

class BookingService extends ChangeNotifier {
  BookingService._() {
    FirebaseAuth.instance.authStateChanges().listen(_loadForUser);
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) _loadForUser(user);
  }

  static final BookingService instance = BookingService._();

  final List<Map<String, dynamic>> _bookings = [];
  int _loadGeneration = 0;
  bool _isLoading = false;
  String? _loadError;

  List<Map<String, dynamic>> get bookings => List.unmodifiable(_bookings);
  bool get isLoading => _isLoading;
  String? get loadError => _loadError;

  Future<void> addBooking({
    required Map<String, String> tour,
    required DateTime travelDate,
    required int travellers,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required int totalPrice,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in before creating a booking.');

    final booking = <String, dynamic>{
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'tour': Map<String, String>.from(tour),
      'tourName': tour['name'] ?? 'Trip',
      'image': tour['image'] ?? '',
      'location': tour['location'] ?? '',
      'travelDate': travelDate,
      'travellers': travellers,
      'travelers': travellers,
      'customerName': customerName,
      'customerEmail': customerEmail,
      'customerPhone': customerPhone,
      'totalPrice': totalPrice,
      'currency': 'PKR',
      'bookingDate': DateTime.now(),
      'status': 'Confirmed',
    };

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('bookings')
        .doc(booking['id'] as String)
        .set({
          ...booking,
          'travelDate': Timestamp.fromDate(travelDate),
          'bookingDate': FieldValue.serverTimestamp(),
        });

    if (FirebaseAuth.instance.currentUser?.uid == user.uid) {
      _bookings.insert(0, booking);
      notifyListeners();
    }
  }

  Future<void> loadBookings() =>
      _loadForUser(FirebaseAuth.instance.currentUser);

  Future<void> _loadForUser(User? user) async {
    final generation = ++_loadGeneration;
    _bookings.clear();
    _loadError = null;
    _isLoading = user != null;
    notifyListeners();

    if (user == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('bookings')
          .orderBy('travelDate')
          .get();
      if (generation != _loadGeneration ||
          FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }

      final loaded = <Map<String, dynamic>>[];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        final date = data['travelDate'];
        data['travelDate'] = date is Timestamp ? date.toDate() : DateTime.now();
        final nestedTour = data['tour'] is Map ? data['tour'] as Map : const {};
        data['tourName'] ??= nestedTour['name'] ?? 'Trip';
        data['image'] ??= nestedTour['image'] ?? '';
        data['location'] ??= nestedTour['location'] ?? '';
        data['travelers'] ??= data['travellers'] ?? 1;
        if (data['currency'] != 'PKR') {
          final oldName = data['tourName'] ?? nestedTour['name'];
          final matches = safarivoTours
              .where((item) => item['name'] == oldName)
              .toList();
          final tour = matches.isEmpty ? null : matches.first;
          final travellers = (data['travellers'] as num?)?.toInt() ?? 1;
          final migratedTotal = tour == null
              ? (data['totalPrice'] as num?)?.toInt() ?? 0
              : (int.tryParse(tour['pricePerPerson'] ?? '') ?? 0) * travellers;
          data['totalPrice'] = migratedTotal;
          data['currency'] = 'PKR';
          try {
            await doc.reference.set({
              'totalPrice': migratedTotal,
              'currency': 'PKR',
            }, SetOptions(merge: true));
          } catch (_) {
            // The saved booking still loads if its legacy-price migration fails.
          }
        }
        loaded.add(data);
      }

      if (generation == _loadGeneration) {
        _bookings
          ..clear()
          ..addAll(loaded.reversed);
      }
    } catch (_) {
      if (generation == _loadGeneration) {
        _loadError =
            'Trips could not be loaded. Check your connection and try again.';
      }
    } finally {
      if (generation == _loadGeneration) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }
}
