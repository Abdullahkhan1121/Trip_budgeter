//=======================================
// TRIPBUDGETER AUTH SCREENS
//=======================================

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import './home_screen.dart';
import './admin_screen.dart';

// TripBudgeter color palette (teal/blue gradient)
const tripGradient = LinearGradient(
  colors: [
    Color(0xFF00695C), // Teal
    Color(0xFF00897B),
    Color(0xFF26A69A), // Light Teal
  ],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

class AuthBackground extends StatelessWidget {
  final String title;
  final Widget child;
  final bool showBack;
  const AuthBackground({
    super.key,
    required this.title,
    required this.child,
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: tripGradient,
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showBack)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    child: const Text(
                      "TripBudgeter",
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          blurRadius: 4,
                          color: Colors.black54,
                          offset: Offset(2, 2),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  child,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // LOGIN LOGIC
  Future<String?> login({
    required String email,
    required String password,
    required BuildContext context,
  }) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );

      UserCredential userCred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      String uid = userCred.user!.uid;
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(uid).get();

      if (!userDoc.exists) {
        if (Navigator.canPop(context)) Navigator.pop(context);
        return "User data not found in database";
      }

      String role = userDoc['role'] ?? 'user';
      if (Navigator.canPop(context)) Navigator.pop(context);

      if (role == 'admin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
      return null;
    } on FirebaseAuthException catch (e) {
      if (Navigator.canPop(context)) Navigator.pop(context);
      return e.message ?? "Login failed";
    } catch (e) {
      if (Navigator.canPop(context)) Navigator.pop(context);
      return e.toString();
    }
  }

  // REGISTER LOGIC
  Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await userCred.user?.updateDisplayName(name);

      await _firestore.collection('users').doc(userCred.user!.uid).set({
        'name': name,
        'email': email,
        'role': 'user',
        'createdAt': FieldValue.serverTimestamp(),
      });

      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? "Registration failed";
    } catch (e) {
      return e.toString();
    }
  }

  // RESET PASSWORD LOGIC
  Future<String?> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? "Failed to send reset email";
    } catch (e) {
      return e.toString();
    }
  }
}

// LOGIN SCREEN
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return AuthBackground(
      title: 'Sign In',
      child: Column(
        children: [
          _buildTextField(_email, 'Email'),
          const SizedBox(height: 12),
          _buildTextField(
            _password,
            'Password',
            obscure: _obscure,
            toggleObscure: () => setState(() => _obscure = !_obscure),
          ),
          const SizedBox(height: 20),
          _buildButton('Login', () async {
            final email = _email.text.trim();
            final password = _password.text;
            if (email.isEmpty || password.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please enter email and password')),
              );
              return;
            }
            final err = await AuthService().login(
              email: email,
              password: password,
              context: context,
            );
            if (err != null) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(err)));
            }
          }),
          const SizedBox(height: 20),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ResetPasswordScreen()),
            ),
            child: const Text('Forgot Password?',
                style: TextStyle(color: Colors.white, fontSize: 15)),
          ),
          const SizedBox(height: 20),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegisterScreen()),
            ),
            child: const Text("Don't have an account? Sign up",
                style: TextStyle(color: Colors.white, fontSize: 15)),
          ),
        ],
      ),
    );
  }
}

// REGISTER SCREEN
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return AuthBackground(
      title: 'Sign Up',
      child: Column(
        children: [
          _buildTextField(_name, 'Full Name'),
          const SizedBox(height: 12),
          _buildTextField(_email, 'Email'),
          const SizedBox(height: 12),
          _buildTextField(
            _password,
            'Password',
            obscure: _obscure,
            toggleObscure: () => setState(() => _obscure = !_obscure),
          ),
          const SizedBox(height: 20),
          _buildButton('Register', () async {
            final name = _name.text.trim();
            final email = _email.text.trim();
            final password = _password.text;

            if (name.isEmpty || email.isEmpty || password.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please fill all fields')),
              );
              return;
            }

            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (_) => const Center(child: CircularProgressIndicator()),
            );

            final err = await AuthService().register(
              name: name,
              email: email,
              password: password,
            );

            Navigator.pop(context);

            if (err != null) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(err)));
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Registered successfully!')),
              );
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            }
          }),
          const SizedBox(height: 20),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ),
            child: const Text('Already have an account? Sign in',
                style: TextStyle(color: Colors.white, fontSize: 15)),
          ),
        ],
      ),
    );
  }
}

// RESET PASSWORD SCREEN
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});
  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _email = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AuthBackground(
      title: 'Reset Password',
      showBack: true,
      child: Column(
        children: [
          _buildTextField(_email, 'Email'),
          const SizedBox(height: 20),
          _buildButton('Send Reset Link', () async {
            final err =
                await AuthService().sendPasswordReset(_email.text.trim());
            if (err != null && mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(err)));
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Email sent')),
              );
              Navigator.pop(context);
            }
          }),
        ],
      ),
    );
  }
}

// UI HELPERS
Widget _buildTextField(TextEditingController controller, String hint,
    {bool obscure = false, VoidCallback? toggleObscure}) {
  return TextField(
    controller: controller,
    style: const TextStyle(color: Colors.white),
    obscureText: obscure,
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: Colors.black.withOpacity(0.3),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      suffixIcon: toggleObscure != null
          ? IconButton(
              icon: Icon(
                obscure ? Icons.visibility : Icons.visibility_off,
                color: Colors.white,
              ),
              onPressed: toggleObscure,
            )
          : null,
    ),
  );
}

Widget _buildButton(String text, VoidCallback onPressed) {
  return SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF26A69A),
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      onPressed: onPressed,
      child: Text(text),
    ),
  );
}
