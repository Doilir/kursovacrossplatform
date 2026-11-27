import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/meal.dart';
import '../utils/format.dart';

/// CRUD записів про їжу в Cloud Firestore.
class MealService {
  MealService._();
  static final MealService instance = MealService._();

  CollectionReference<Map<String, dynamic>> get _meals {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('meals');
  }

  /// Записи за конкретний день (за зростанням часу).
  Stream<List<Meal>> mealsForDay(DateTime day) {
    final from = startOfDay(day);
    final to = nextDay(day);
    return _meals
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .where('date', isLessThan: Timestamp.fromDate(to))
        .orderBy('date')
        .snapshots()
        .map((s) => s.docs.map(Meal.fromDoc).toList());
  }

  /// Записи починаючи з вказаної дати (за спаданням часу).
  Stream<List<Meal>> mealsSince(DateTime from) {
    return _meals
        .where('date',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay(from)))
        .orderBy('date', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Meal.fromDoc).toList());
  }

  Future<void> add(Meal meal) => _meals.add(meal.toMap());

  Future<void> update(Meal meal) => _meals.doc(meal.id).update(meal.toMap());

  Future<void> delete(String id) => _meals.doc(id).delete();
}
