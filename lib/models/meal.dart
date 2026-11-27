import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum MealType {
  breakfast('Сніданок', Icons.free_breakfast),
  lunch('Обід', Icons.lunch_dining),
  dinner('Вечеря', Icons.dinner_dining),
  snack('Перекус', Icons.cookie);

  const MealType(this.label, this.icon);
  final String label;
  final IconData icon;

  static MealType fromName(String? name) => MealType.values.firstWhere(
        (t) => t.name == name,
        orElse: () => MealType.snack,
      );
}

/// Запис про спожиту їжу. Колекція: users/{uid}/meals/{id}
class Meal {
  final String id;
  final String name;
  final int calories;
  final MealType type;
  final DateTime date;

  const Meal({
    required this.id,
    required this.name,
    required this.calories,
    required this.type,
    required this.date,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'calories': calories,
        'type': type.name,
        'date': Timestamp.fromDate(date),
      };

  factory Meal.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Meal(
      id: doc.id,
      name: (d['name'] ?? '') as String,
      calories: ((d['calories'] ?? 0) as num).toInt(),
      type: MealType.fromName(d['type'] as String?),
      date: ((d['date'] as Timestamp?) ?? Timestamp.now()).toDate(),
    );
  }
}
