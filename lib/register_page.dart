import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final collegeController = TextEditingController();
  final deptController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  String selectedSemester = 'Semester I';
  String selectedRole = 'student';
  bool loading = false;
  bool hidePassword = true;

  final List<String> semesters = [
    'Semester I',
    'Semester II',
    'Semester III',
    'Semester IV',
    'Semester V',
    'Semester VI',
  ];

  Future<void> registerUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final supabase = Supabase.instance.client;

      final authResponse = await supabase.auth.signUp(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final user = authResponse.user;
      if (user == null) throw 'User creation failed';

      await supabase.from('users').insert({
        'id': user.id,
        'name': nameController.text.trim(),
        'college': collegeController.text.trim(),
        'department': deptController.text.trim(),
        'email': emailController.text.trim(),
        'role': selectedRole,
        'semester': selectedRole == 'student' ? selectedSemester : null,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🎉 Registration Successful')),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }

    setState(() => loading = false);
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                const SizedBox(height: 18),

                // 🌀 Logo
                const Text(
                  'Catchy',
                  style: TextStyle(
                    fontSize: 34,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.6,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Create your account',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),

                const SizedBox(height: 32),

                // 🧾 FORM CARD
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _input(
                          controller: nameController,
                          label: 'Name',
                          icon: Icons.person,
                        ),
                        _gap(),
                        _input(
                          controller: collegeController,
                          label: 'College',
                          icon: Icons.apartment,
                        ),
                        _gap(),
                        _input(
                          controller: deptController,
                          label: 'Department',
                          icon: Icons.account_tree,
                        ),
                        _gap(),
                        DropdownButtonFormField<String>(
                          value: selectedRole,
                          decoration: _dropdownDecoration('Role', Icons.badge),
                          items: const [
                            DropdownMenuItem(
                                value: 'student', child: Text('Student')),
                            DropdownMenuItem(
                                value: 'faculty', child: Text('Faculty')),
                          ],
                          onChanged: (v) => setState(() => selectedRole = v!),
                        ),
                        _gap(),
                        DropdownButtonFormField<String>(
                          value: selectedSemester,
                          decoration:
                              _dropdownDecoration('Semester', Icons.school)
                                  .copyWith(
                            filled: selectedRole != 'student',
                            fillColor: selectedRole != 'student'
                                ? Colors.grey.shade200
                                : null,
                          ),
                          items: semesters
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: selectedRole == 'student'
                              ? (v) => setState(() => selectedSemester = v!)
                              : null,
                        ),
                        _gap(),
                        _input(
                          controller: emailController,
                          label: 'Email',
                          icon: Icons.email,
                          keyboard: TextInputType.emailAddress,
                          validator: (v) =>
                              v!.contains('@') ? null : 'Enter valid email',
                        ),
                        _gap(),
                        TextFormField(
                          controller: passwordController,
                          obscureText: hidePassword,
                          validator: (v) =>
                              v!.length < 6 ? 'Min 6 characters' : null,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock),
                            suffixIcon: IconButton(
                              icon: Icon(hidePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                              onPressed: () =>
                                  setState(() => hidePassword = !hidePassword),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: loading ? null : registerUser,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6A11CB),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: loading
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : const Text(
                                    'Register',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 🔹 Helpers
  Widget _input({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      validator: validator ?? (v) => v!.isEmpty ? 'Required' : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  InputDecoration _dropdownDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }

  Widget _gap() => const SizedBox(height: 14);
}
