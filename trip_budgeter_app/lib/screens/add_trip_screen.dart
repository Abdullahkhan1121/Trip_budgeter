import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ✅ Background with gradient
const darkGreenGradient = LinearGradient(
  colors: [
    Color.fromARGB(255, 0, 43, 0), // Dark Green
    Color.fromARGB(255, 0, 43, 0), // Dark Green
    Color.fromARGB(255, 67, 153, 111), // Green Accent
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
            decoration: BoxDecoration(gradient: darkGreenGradient),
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
                  const Text(
                    "TripBudgeter",
                    style: TextStyle(
                      fontFamily: "RusticRoadway",
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: "RusticRoadway",
                      color: Colors.white,
                      fontSize: 26,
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

// ---------------- Add / Edit Trip Screen ----------------
class AddTripScreen extends StatefulWidget {
  final String? tripId; // null = new trip
  final Map<String, dynamic>? tripData;

  const AddTripScreen({super.key, this.tripId, this.tripData});

  @override
  State<AddTripScreen> createState() => _AddTripScreenState();
}

class _AddTripScreenState extends State<AddTripScreen> {
  final TextEditingController tripNameController = TextEditingController();
  final TextEditingController descController = TextEditingController();
  final TextEditingController budgetController = TextEditingController();

  Uint8List? tripImageBytes;
  String tripImageBase64 = "";
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.tripData != null) {
      // Pre-fill fields for editing
      tripNameController.text = widget.tripData!["name"] ?? "";
      descController.text = widget.tripData!["description"] ?? "";
      budgetController.text = widget.tripData!["budget"]?.toString() ?? "";
      tripImageBase64 = widget.tripData!["imageBase64"] ?? "";
      if (tripImageBase64.isNotEmpty) {
        tripImageBytes = base64Decode(tripImageBase64);
      }
    }
  }

  // ---------------- IMAGE PICKER ----------------
  Future<void> pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? pickedFile =
          await picker.pickImage(source: ImageSource.gallery);

      if (pickedFile != null) {
        final Uint8List bytes = await pickedFile.readAsBytes();
        if (bytes.isEmpty) throw Exception("Image is empty");

        setState(() {
          tripImageBytes = bytes;
          tripImageBase64 = base64Encode(bytes);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error picking image: $e")),
        );
      }
    }
  }

  // ---------------- SAVE TRIP ----------------
  Future<void> saveTrip() async {
    if (tripNameController.text.trim().isEmpty ||
        budgetController.text.trim().isEmpty ||
        tripImageBase64.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please fill all fields & add image")),
        );
      }
      return;
    }

    try {
      setState(() => isLoading = true);

      final tripData = {
        "name": tripNameController.text.trim(),
        "description": descController.text.trim(),
        "budget": double.tryParse(budgetController.text.trim()) ?? 0.0,
        "imageBase64": tripImageBase64,
        "updatedAt": FieldValue.serverTimestamp(),
      };

      if (widget.tripId == null) {
        // Add New Trip
        tripData["createdAt"] = FieldValue.serverTimestamp();
        await FirebaseFirestore.instance.collection("trips").add(tripData);
      } else {
        // Edit Existing Trip
        await FirebaseFirestore.instance
            .collection("trips")
            .doc(widget.tripId)
            .update(tripData);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.tripId == null
                  ? "Trip added successfully"
                  : "Trip updated successfully",
            ),
          ),
        );

        Navigator.pop(context); // ✅ back after saving
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.tripId != null;

    return AuthBackground(
      title: isEditing ? "Edit Trip" : "Add New Trip",
      showBack: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image Picker
          GestureDetector(
            onTap: pickImage,
            child: Container(
              height: 150,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white24),
                image: tripImageBytes != null
                    ? DecorationImage(
                        image: MemoryImage(tripImageBytes!), fit: BoxFit.cover)
                    : null,
              ),
              child: tripImageBytes == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate,
                            color: Colors.greenAccent, size: 40),
                        SizedBox(height: 8),
                        Text("Tap to select trip image",
                            style:
                                TextStyle(color: Colors.white, fontSize: 14)),
                      ],
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 20),

          // Trip Name
          TextField(
            controller: tripNameController,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration("Trip Name", Icons.card_travel),
          ),
          const SizedBox(height: 20),

          // Description
          TextField(
            controller: descController,
            style: const TextStyle(color: Colors.white),
            maxLines: 3,
            decoration: _inputDecoration("Description", Icons.description),
          ),
          const SizedBox(height: 20),

          // Budget
          TextField(
            controller: budgetController,
            style: const TextStyle(color: Colors.white),
            keyboardType: TextInputType.number,
            decoration: _inputDecoration("Budget (USD)", Icons.attach_money),
          ),
          const SizedBox(height: 30),

          // Save Button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.greenAccent,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: isLoading ? null : saveTrip,
            icon: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                : const Icon(Icons.save),
            label: Text(
              isLoading
                  ? "Saving..."
                  : (isEditing ? "Update Trip" : "Add Trip"),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: Colors.greenAccent),
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white54),
      filled: true,
      fillColor: Colors.black.withOpacity(0.3),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white24),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.greenAccent),
      ),
    );
  }
}
