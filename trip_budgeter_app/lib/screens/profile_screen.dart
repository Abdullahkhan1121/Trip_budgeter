import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home_screen.dart';
import 'auth_screens.dart';

const darkGreenGradient = LinearGradient(
  colors: [
    Color(0xFF002B00),
    Color(0xFF003D1C),
    Color(0xFF43996F),
  ],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? user;
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();

  int tripsPlanned = 0;
  int budgetsCreated = 0;
  int feedbacksGiven = 0;

  @override
  void initState() {
    super.initState();
    user = _auth.currentUser;
    nameController.text = user?.displayName ?? '';
    emailController.text = user?.email ?? '';
    _loadUserStats();
  }

  Future<void> _loadUserStats() async {
    if (user == null) return;

    final userEmail = user!.email ?? '';

    final tripsSnapshot = await _firestore
        .collection("trips")
        .where("userEmail", isEqualTo: userEmail)
        .get();

    final budgetsSnapshot = await _firestore
        .collection("budgets")
        .where("userEmail", isEqualTo: userEmail)
        .get();

    final feedbacksSnapshot = await _firestore
        .collection("feedbacks")
        .where("userEmail", isEqualTo: userEmail)
        .get();

    setState(() {
      tripsPlanned = tripsSnapshot.size;
      budgetsCreated = budgetsSnapshot.size;
      feedbacksGiven = feedbacksSnapshot.size;
    });
  }

  Future<void> _updateProfile() async {
    if (user == null) return;

    await user!.updateDisplayName(nameController.text);
    await user!.updateEmail(emailController.text);
    await user!.reload();
    user = _auth.currentUser;

    _showMessage("✅ Profile updated successfully");
    setState(() {});
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _buildDrawer(),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(decoration: BoxDecoration(gradient: darkGreenGradient)),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 20),

                  // Drawer Icon + Profile Heading
                  Row(
                    children: [
                      Builder(
                        builder: (context) => IconButton(
                          icon: const Icon(Icons.menu, color: Colors.white),
                          onPressed: () {
                            Scaffold.of(context).openDrawer();
                          },
                        ),
                      ),
                      const Expanded(
                        child: Center(
                          child: Text(
                            "My Profile",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 48), // balance
                    ],
                  ),

                  const SizedBox(height: 20),
                  const CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.person, size: 50, color: Colors.white),
                  ),
                  const SizedBox(height: 20),

                  // Editable name
                  TextField(
                    controller: nameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration("Name"),
                  ),
                  const SizedBox(height: 12),

                  // Editable email
                  TextField(
                    controller: emailController,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration("Email"),
                  ),
                  const SizedBox(height: 12),

                  ElevatedButton(
                    onPressed: _updateProfile,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.greenAccent),
                    child: const Text("Update Profile",
                        style: TextStyle(color: Colors.black)),
                  ),

                  const SizedBox(height: 30),

                  // User statistics (TripBudgeter style)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatCard("Trips Planned", tripsPlanned, Icons.flight_takeoff),
                      _buildStatCard("Budgets", budgetsCreated, Icons.attach_money),
                      _buildStatCard("Feedbacks", feedbacksGiven, Icons.feedback),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.white24),
        borderRadius: BorderRadius.circular(8),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.greenAccent),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildStatCard(String title, int count, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.greenAccent, size: 30),
          const SizedBox(height: 6),
          Text('$count',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(title,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: Container(
        decoration: const BoxDecoration(gradient: darkGreenGradient),
        child: Column(
          children: [
            const DrawerHeader(
              margin: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              child: Center(
                child: Text(
                  "TripBudgeter",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ListTile(
                    leading: const Icon(Icons.home, color: Colors.white),
                    title: const Text("Home",
                        style: TextStyle(color: Colors.white70)),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const HomeScreen()),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.person, color: Colors.white),
                    title: const Text("Profile",
                        style: TextStyle(color: Colors.white70)),
                    onTap: () {
                      Navigator.pop(context);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.white),
                    title: const Text("Logout",
                        style: TextStyle(color: Colors.white70)),
                    onTap: () async {
                      Navigator.pop(context);
                      await _auth.signOut();
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
            const Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.all(12.0),
                child: Text(
                  "v1.0 TripBudgeter",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
