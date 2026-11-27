import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/meal.dart';
import '../services/auth_service.dart';
import '../services/meal_service.dart';
import '../utils/format.dart';

/// Екран створення / редагування запису про їжу.
class AddEditMealScreen extends StatefulWidget {
  const AddEditMealScreen({super.key, this.meal, required this.initialDay});

  final Meal? meal;
  final DateTime initialDay;

  @override
  State<AddEditMealScreen> createState() => _AddEditMealScreenState();
}

class _AddEditMealScreenState extends State<AddEditMealScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.meal?.name ?? '');
  late final TextEditingController _calories = TextEditingController(
      text: widget.meal != null ? '${widget.meal!.calories}' : '');
  late MealType _type = widget.meal?.type ?? _guessType();
  late DateTime _date = widget.meal?.date ?? _initialDateTime();
  bool _saving = false;

  bool get _editing => widget.meal != null;

  DateTime _initialDateTime() {
    final now = DateTime.now();
    final d = widget.initialDay;
    return DateTime(d.year, d.month, d.day, now.hour, now.minute);
  }

  MealType _guessType() {
    final h = DateTime.now().hour;
    if (h < 11) return MealType.breakfast;
    if (h < 16) return MealType.lunch;
    if (h < 21) return MealType.dinner;
    return MealType.snack;
  }

  @override
  void dispose() {
    _name.dispose();
    _calories.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null) {
      setState(() =>
          _date = DateTime(d.year, d.month, d.day, _date.hour, _date.minute));
    }
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (t != null) {
      setState(() =>
          _date = DateTime(_date.year, _date.month, _date.day, t.hour, t.minute));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final meal = Meal(
      id: widget.meal?.id ?? '',
      name: _name.text.trim(),
      calories: int.parse(_calories.text.trim()),
      type: _type,
      date: _date,
    );
    try {
      if (_editing) {
        await MealService.instance.update(meal);
      } else {
        await MealService.instance.add(meal);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(_editing ? 'Редагувати запис' : 'Новий запис')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Назва страви',
                    prefixIcon: Icon(Icons.fastfood_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Введіть назву'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _calories,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Калорійність',
                    suffixText: 'ккал',
                    prefixIcon: Icon(Icons.local_fire_department_outlined),
                  ),
                  validator: (v) {
                    final n = int.tryParse(v?.trim() ?? '');
                    if (n == null) return 'Введіть число';
                    if (n <= 0 || n > 10000) return 'Від 1 до 10000';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Text('Прийом їжі',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final t in MealType.values)
                      ChoiceChip(
                        avatar: Icon(t.icon, size: 18),
                        label: Text(t.label),
                        selected: _type == t,
                        onSelected: (_) => setState(() => _type = t),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today),
                        label: Text(formatDayShort(_date)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickTime,
                        icon: const Icon(Icons.access_time),
                        label: Text(formatTime(_date)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Зберегти'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
