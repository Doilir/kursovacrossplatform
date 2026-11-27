import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import 'delete_account_screen.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late final Stream<Map<String, dynamic>> _profile =
      AuthService.instance.profileStream();

  Future<void> _editGoal(int current) async {
    final ctrl = TextEditingController(text: '$current');
    final goal = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Денна норма калорій'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(suffixText: 'ккал'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Скасувати')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 40)),
            onPressed: () {
              final n = int.tryParse(ctrl.text);
              if (n != null && n >= 500 && n <= 10000) Navigator.pop(ctx, n);
            },
            child: const Text('Зберегти'),
          ),
        ],
      ),
    );
    if (goal != null) await AuthService.instance.setDailyGoal(goal);
  }

  @override
  Widget build(BuildContext context) {
    final User? user = AuthService.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Профіль')),
      body: StreamBuilder<Map<String, dynamic>>(
        stream: _profile,
        builder: (context, snap) {
          final data = snap.data ?? {};
          final name = (data['name'] ?? user?.displayName ?? '—') as String;
          final goal = ((data['dailyGoal'] ?? kDefaultDailyGoal) as num).toInt();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 40,
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(fontSize: 32),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                  child: Text(name,
                      style: Theme.of(context).textTheme.titleLarge)),
              Center(child: Text(user?.email ?? '')),
              const SizedBox(height: 24),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: const Text('Денна норма калорій'),
                  subtitle: Text('$goal ккал'),
                  trailing: const Icon(Icons.edit),
                  onTap: () => _editGoal(goal),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                onPressed: () => AuthService.instance.signOut(),
                icon: const Icon(Icons.logout),
                label: const Text('Вийти'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const DeleteAccountScreen())),
                icon: const Icon(Icons.delete_forever),
                label: const Text('Видалити обліковий запис'),
              ),
            ],
          );
        },
      ),
    );
  }
}
