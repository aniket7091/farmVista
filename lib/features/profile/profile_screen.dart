import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gap/gap.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'dart:async';

import '../../widgets/translated_text.dart';
import '../../widgets/translated_text_form_field.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final User? currentUser = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String userName = "Loading...";
  String userEmail = "Loading...";
  bool isLoading = false;
  bool isEmailVerified = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _checkEmailVerified();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    if (currentUser != null) {
      try {
        DocumentSnapshot userDoc =
        await _firestore.collection('users').doc(currentUser!.uid).get();

        if (userDoc.exists) {
          setState(() {
            userName = userDoc['fullName'] ?? currentUser!.displayName ?? "User";
            userEmail = userDoc['email'] ?? currentUser!.email ?? "No Email";
            isLoading = false;
          });
        } else {
          setState(() {
            userName = currentUser!.displayName ?? "User";
            userEmail = currentUser!.email ?? "No Email";
            isLoading = false;
          });
        }
      } catch (e) {
        setState(() {
          userName = currentUser!.displayName ?? "User";
          userEmail = currentUser!.email ?? "No Email";
          isLoading = false;
        });
      }
    }
  }

  Future<void> _checkEmailVerified() async {
    if (currentUser != null) {
      await currentUser!.reload();
      final user = FirebaseAuth.instance.currentUser;
      setState(() {
        isEmailVerified = user?.emailVerified ?? false;
      });
    }
  }

  Future<void> _sendVerificationEmail() async {
    try {
      if (currentUser != null && !currentUser!.emailVerified) {
        await currentUser!.sendEmailVerification();
        _showSnackBar(
          "Verification email sent to ${currentUser!.email}",
          Colors.green,
        );
        _startEmailVerificationCheck();
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'too-many-requests') {
        _showSnackBar(
          "Too many requests. Please try again later.",
          Colors.orange,
        );
      } else {
        _showSnackBar("Error: ${e.message}", Colors.red);
      }
    }
  }

  void _startEmailVerificationCheck() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      await currentUser?.reload();
      final user = FirebaseAuth.instance.currentUser;
      if (user?.emailVerified ?? false) {
        timer.cancel();
        setState(() {
          isEmailVerified = true;
        });
        _showSnackBar("Email verified successfully!", Colors.green);
      }
    });
  }

  Future<bool> _changePassword(
      String currentPassword, String newPassword) async {
    if (currentUser?.email == null) {
      _showSnackBar("No email associated with this account", Colors.red);
      return false;
    }

    try {
      final credential = EmailAuthProvider.credential(
        email: currentUser!.email!,
        password: currentPassword,
      );

      await currentUser!.reauthenticateWithCredential(credential);
      await currentUser!.updatePassword(newPassword);

      _showSnackBar("Password changed successfully!", Colors.green);
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password') {
        _showSnackBar("Current password is incorrect", Colors.red);
      } else if (e.code == 'weak-password') {
        _showSnackBar(
            "New password is too weak. Use at least 6 characters", Colors.red);
      } else if (e.code == 'requires-recent-login') {
        _showSnackBar(
            "Please logout and login again to change password", Colors.orange);
      } else {
        _showSnackBar("Error: ${e.message}", Colors.red);
      }
      return false;
    } catch (e) {
      _showSnackBar("An error occurred: $e", Colors.red);
      return false;
    }
  }

  void _showSnackBar(String message, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TranslatedText(
            message,
            style: GoogleFonts.poppins(color: Colors.white),
          ),
          backgroundColor: color,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: Colors.green.shade900),
          onPressed: () => Navigator.pop(context),
        ),
        title: TranslatedText(
          "Profile",
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.green.shade900,
          ),
        ),
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        child: Column(
          children: [
            const Gap(10),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade800, Colors.green.shade500],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withValues(alpha: 0.4),
                    spreadRadius: 0,
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.white,
                          child: currentUser?.photoURL != null
                              ? ClipOval(
                            child: Image.network(
                              currentUser!.photoURL!,
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                          )
                              : Icon(Icons.person,
                              size: 50, color: Colors.green.shade900),
                        ),
                      ),
                      if (isEmailVerified)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 5,
                                ),
                              ],
                            ),
                            child: const Icon(Icons.verified,
                                color: Colors.blue, size: 20),
                          ),
                        ),
                    ],
                  ),
                  const Gap(16),
                  Text(
                    userName,
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Gap(4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      userEmail,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.95),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Gap(30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  if (!isEmailVerified) _buildEmailVerificationBanner(),
                  _buildProfileOption(
                    icon: Icons.lock_reset_outlined,
                    title: "Change Password",
                    subtitle: "Update your account password",
                    onTap: _showChangePasswordDialog,
                    color: Colors.orange,
                  ),
                  const Gap(16),
                  _buildInfoCard(
                    icon: Icons.person_outline,
                    title: "Account Information",
                    children: [
                      _buildInfoRow("Full Name", userName),
                      const Divider(height: 24),
                      _buildInfoRow("Email", userEmail),
                      const Divider(height: 24),
                      _buildInfoRow(
                        "Email Verified",
                        isEmailVerified ? "Verified" : "Not Verified",
                        valueColor:
                        isEmailVerified ? Colors.green : Colors.orange,
                        isBadge: true,
                      ),
                      const Divider(height: 24),
                      _buildInfoRow(
                        "Member Since",
                        currentUser?.metadata.creationTime
                            ?.toString()
                            .split(' ')[0] ??
                            "N/A",
                      ),
                    ],
                  ),
                  const Gap(30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmailVerificationBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.warning_amber_rounded,
                    color: Colors.orange.shade800, size: 24),
              ),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TranslatedText("Email Not Verified",
                        style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.orange.shade900)),
                    const Gap(2),
                    TranslatedText(
                        "Verify to access all features",
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.orange.shade800)),
                  ],
                ),
              ),
            ],
          ),
          const Gap(16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _sendVerificationEmail,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange.shade700,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: TranslatedText("Send Verification Email",
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.05),
              spreadRadius: 0,
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const Gap(16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TranslatedText(title,
                      style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87)),
                  const Gap(4),
                  TranslatedText(subtitle,
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: Colors.grey[500])),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.grey[300], size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.grey.withValues(alpha: 0.05),
              spreadRadius: 0,
              blurRadius: 20,
              offset: const Offset(0, 4))
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.green.shade700, size: 24),
              const Gap(12),
              TranslatedText(title,
                  style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87)),
            ],
          ),
          const Gap(20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor, bool isBadge = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TranslatedText(label,
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[500])),
          isBadge
              ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: valueColor?.withValues(alpha: 0.1) ?? Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              value,
              style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? Colors.black87),
            ),
          )
              : Flexible(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: valueColor ?? Colors.black87),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => _ChangePasswordDialog(
        onPasswordChange: _changePassword,
        onShowSnackBar: _showSnackBar,
      ),
    );
  }
}

// ✅ Separate StatefulWidget for Dialog with Microphone Support
class _ChangePasswordDialog extends StatefulWidget {
  final Future<bool> Function(String currentPassword, String newPassword)
  onPasswordChange;
  final void Function(String message, Color color) onShowSnackBar;

  const _ChangePasswordDialog({
    required this.onPasswordChange,
    required this.onShowSnackBar,
  });

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final TextEditingController currentPasswordController =
  TextEditingController();
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController =
  TextEditingController();

  bool obscureCurrentPassword = true;
  bool obscureNewPassword = true;
  bool obscureConfirmPassword = true;

  // ✅ Speech to text
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _activeField = '';

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
  }

  @override
  void dispose() {
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  // ✅ Start listening
  Future<void> _startListening(String fieldName) async {
    bool available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
      onError: (error) {
        widget.onShowSnackBar('Error: ${error.errorMsg}', Colors.red);
        setState(() => _isListening = false);
      },
    );

    if (available) {
      setState(() {
        _isListening = true;
        _activeField = fieldName;
      });

      _speech.listen(
        onResult: (result) {
          setState(() {
            final recognizedText = result.recognizedWords;
            if (fieldName == 'current') {
              currentPasswordController.text = recognizedText;
            } else if (fieldName == 'new') {
              newPasswordController.text = recognizedText;
            } else if (fieldName == 'confirm') {
              confirmPasswordController.text = recognizedText;
            }
          });
        },
      );
    } else {
      widget.onShowSnackBar('Speech recognition not available', Colors.red);
    }
  }

  // ✅ Stop listening
  void _stopListening() {
    _speech.stop();
    setState(() {
      _isListening = false;
      _activeField = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(Icons.lock_reset, color: Colors.green.shade700),
          const Gap(10),
          TranslatedText("Change Password",
              style: GoogleFonts.poppins(
                  fontSize: 20, fontWeight: FontWeight.w600)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPasswordFieldWithMic(
              controller: currentPasswordController,
              label: "Current Password",
              obscureText: obscureCurrentPassword,
              fieldName: 'current',
              onToggleVisibility: () =>
                  setState(() => obscureCurrentPassword = !obscureCurrentPassword),
            ),
            const Gap(15),
            _buildPasswordFieldWithMic(
              controller: newPasswordController,
              label: "New Password",
              obscureText: obscureNewPassword,
              fieldName: 'new',
              onToggleVisibility: () =>
                  setState(() => obscureNewPassword = !obscureNewPassword),
            ),
            const Gap(15),
            _buildPasswordFieldWithMic(
              controller: confirmPasswordController,
              label: "Confirm New Password",
              obscureText: obscureConfirmPassword,
              fieldName: 'confirm',
              onToggleVisibility: () =>
                  setState(() => obscureConfirmPassword = !obscureConfirmPassword),
            ),
            const Gap(10),
            TranslatedText("Password must be at least 6 characters",
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: TranslatedText("Cancel",
              style: GoogleFonts.poppins(
                  color: Colors.grey[600], fontWeight: FontWeight.w500)),
        ),
        ElevatedButton(
          onPressed: () async {
            if (currentPasswordController.text.isEmpty ||
                newPasswordController.text.isEmpty ||
                confirmPasswordController.text.isEmpty) {
              widget.onShowSnackBar("Please fill all fields", Colors.red);
              return;
            }

            if (newPasswordController.text.length < 6) {
              widget.onShowSnackBar(
                  "New password must be at least 6 characters", Colors.red);
              return;
            }

            if (newPasswordController.text != confirmPasswordController.text) {
              widget.onShowSnackBar("New passwords do not match", Colors.red);
              return;
            }

            if (currentPasswordController.text == newPasswordController.text) {
              widget.onShowSnackBar(
                  "Current and new password are the same", Colors.orange);
              return;
            }

            Navigator.pop(context);

            await widget.onPasswordChange(
              currentPasswordController.text,
              newPasswordController.text,
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade700,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: TranslatedText("Change Password",
              style: GoogleFonts.poppins(
                  color: Colors.white, fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }

  // ✅ Password field with microphone button
  Widget _buildPasswordFieldWithMic({
    required TextEditingController controller,
    required String label,
    required bool obscureText,
    required String fieldName,
    required VoidCallback onToggleVisibility,
  }) {
    final bool isListeningThisField = _isListening && _activeField == fieldName;

    return TranslatedTextFormField(
      controller: controller,
      labelText: label,
      obscureText: obscureText,
      prefixIcon: const Icon(CupertinoIcons.lock_fill, color: Colors.green, size: 22),
      suffixIcon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ✅ Microphone button
          IconButton(
            icon: Icon(
              isListeningThisField ? Icons.mic : Icons.mic_none,
              color: isListeningThisField ? Colors.red : Colors.grey[600],
              size: 22,
            ),
            onPressed: () {
              if (isListeningThisField) {
                _stopListening();
              } else {
                _startListening(fieldName);
              }
            },
          ),
          // ✅ Eye icon
          IconButton(
            icon: Icon(
              obscureText ? CupertinoIcons.eye_slash_fill : CupertinoIcons.eye_fill,
              color: Colors.grey[600],
              size: 22,
            ),
            onPressed: onToggleVisibility,
          ),
        ],
      ),
    );
  }
}
