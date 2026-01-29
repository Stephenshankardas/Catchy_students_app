import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MembersPage extends StatefulWidget {
  final String groupId;

  const MembersPage({super.key, required this.groupId});

  @override
  State<MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends State<MembersPage> {
  final client = Supabase.instance.client;
  bool loading = true;

  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> faculties = [];

  @override
  void initState() {
    super.initState();
    fetchMembers();
  }

  Future<void> fetchMembers() async {
    try {
      final data = await client
          .from('group_members')
          .select('role, users(name, email)')
          .eq('group_id', widget.groupId);

      final List<Map<String, dynamic>> stu = [];
      final List<Map<String, dynamic>> fac = [];

      for (final row in data) {
        final role = row['role'];
        final user = row['users'];
        if (user == null) continue;

        final member = {
          'name': user['name'],
          'email': user['email'],
        };

        if (role == 'faculty') {
          fac.add(member);
        } else {
          stu.add(member);
        }
      }

      setState(() {
        students = stu;
        faculties = fac;
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  // 🧩 SECTION UI
  Widget section({
    required String title,
    required IconData icon,
    required List<Map<String, dynamic>> members,
  }) {
    if (members.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),

        // SECTION HEADER
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF6A11CB),
                    Color(0xFF8E2DE2),
                  ],
                ),
              ),
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // MEMBER LIST
        ...members.map(
          (m) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                // AVATAR
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF6A11CB).withOpacity(0.12),
                  ),
                  child: Icon(
                    icon,
                    color: const Color(0xFF6A11CB),
                  ),
                ),
                const SizedBox(width: 14),

                // NAME + EMAIL
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m['name'] ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        m['email'] ?? '',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Members',
          style: TextStyle(
            fontStyle: FontStyle.italic,
            letterSpacing: 1.2,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF4EDFF),
              Colors.white,
            ],
          ),
        ),
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (faculties.isEmpty && students.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.only(top: 60),
                          child: Text(
                            'No members found',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                    section(
                      title: 'Faculty',
                      icon: Icons.school_rounded,
                      members: faculties,
                    ),
                    section(
                      title: 'Students',
                      icon: Icons.person_rounded,
                      members: students,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
