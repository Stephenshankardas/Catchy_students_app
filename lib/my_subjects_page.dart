import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MySubjectsPage extends StatefulWidget {
  const MySubjectsPage({super.key});

  @override
  State<MySubjectsPage> createState() => _MySubjectsPageState();
}

class _MySubjectsPageState extends State<MySubjectsPage> {
  final client = Supabase.instance.client;
  bool loading = true;

  List<Map<String, dynamic>> mySubjects = [];

  @override
  void initState() {
    super.initState();
    fetchMySubjects();
  }

  Future<void> fetchMySubjects() async {
    try {
      final user = client.auth.currentUser;
      if (user == null) return;

      final data = await client
          .from('group_members')
          .select('group_id, subject_groups(subject_name)')
          .eq('user_id', user.id)
          .eq('role', 'faculty');

      setState(() {
        mySubjects = List<Map<String, dynamic>>.from(data);
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> removeSubject(String groupId) async {
    final user = client.auth.currentUser;
    if (user == null) return;

    await client
        .from('group_members')
        .delete()
        .eq('group_id', groupId)
        .eq('user_id', user.id);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Subject removed')),
    );

    fetchMySubjects(); // refresh
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Subjects'),
        centerTitle: true,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : mySubjects.isEmpty
              ? const Center(
                  child: Text(
                    'No subjects joined yet',
                    style: TextStyle(fontSize: 16),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: mySubjects.length,
                  itemBuilder: (context, index) {
                    final item = mySubjects[index];
                    final groupId = item['group_id'];
                    final subjectName =
                        item['subject_groups']?['subject_name'] ?? 'Subject';

                    return Card(
                      child: ListTile(
                        title: Text(subjectName),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => removeSubject(groupId),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
