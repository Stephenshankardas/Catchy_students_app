import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PerformancePage extends StatefulWidget {
  const PerformancePage({super.key});

  @override
  State<PerformancePage> createState() => _PerformancePageState();
}

class _PerformancePageState extends State<PerformancePage> {
  final client = Supabase.instance.client;

  bool loading = true;
  List<Map<String, dynamic>> subjects = [];
  Map<String, TextEditingController> markControllers = {};

  double? percentage;
  double? cgpa;

  @override
  void initState() {
    super.initState();
    fetchSubjects();
  }

  Future<void> fetchSubjects() async {
    try {
      final user = client.auth.currentUser;
      if (user == null) return;

      final userData = await client
          .from('users')
          .select('semester')
          .eq('id', user.id)
          .single();

      final data = await client
          .from('subjects')
          .select('id, subject_name')
          .eq('semester', userData['semester']);

      for (final sub in data) {
        markControllers[sub['id']] = TextEditingController();
      }

      setState(() {
        subjects = List<Map<String, dynamic>>.from(data);
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void calculatePercentage() {
    double total = 0;
    int count = 0;

    for (final controller in markControllers.values) {
      final mark = double.tryParse(controller.text);
      if (mark != null && mark >= 0 && mark <= 100) {
        total += mark;
        count++;
      }
    }

    if (count == 0) return;

    setState(() {
      percentage = (total / (count * 100)) * 100;
      cgpa = null;
    });
  }

  int gradePoint(double mark) {
    if (mark >= 90) return 10;
    if (mark >= 80) return 9;
    if (mark >= 70) return 8;
    if (mark >= 60) return 7;
    return 6;
  }

  void calculateCGPA() {
    double totalPoints = 0;
    int count = 0;

    for (final controller in markControllers.values) {
      final mark = double.tryParse(controller.text);
      if (mark != null && mark >= 0 && mark <= 100) {
        totalPoints += gradePoint(mark);
        count++;
      }
    }

    if (count == 0) return;

    setState(() {
      cgpa = totalPoints / count;
      percentage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF6A11CB),
              Color(0xFF8E2DE2),
            ],
          ),
        ),
        child: SafeArea(
          child: loading
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                )
              : Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 🔙 HEADER
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back_ios_new,
                                color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Performance',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // 📝 SUBJECT MARKS
                      Expanded(
                        child: ListView(
                          children: [
                            const Text(
                              'Enter your marks',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ...subjects.map((sub) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(16),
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
                                    Expanded(
                                      child: Text(
                                        sub['subject_name'],
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 80,
                                      child: TextField(
                                        controller: markControllers[sub['id']],
                                        keyboardType: TextInputType.number,
                                        decoration: InputDecoration(
                                          hintText: '0–100',
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 12, vertical: 10),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // 🔘 ACTION BUTTONS
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: calculatePercentage,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF6A11CB),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text('Calculate %'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: calculateCGPA,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF6A11CB),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text('Calculate CGPA'),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // 📊 RESULT
                      if (percentage != null || cgpa != null)
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'Result',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (percentage != null)
                                Text(
                                  'Percentage: ${percentage!.toStringAsFixed(2)}%',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              if (cgpa != null)
                                Text(
                                  'CGPA: ${cgpa!.toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              const SizedBox(height: 8),
                              const Text(
                                'For self-assessment only',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
