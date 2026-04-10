import 'dart:ui';
import 'package:farmvista/core/Strings/AppStrings.dart';
import 'package:farmvista/features/Auth/sign_Up.dart' hide TranslatedTextFormField;
import 'package:farmvista/features/home/home_screen.dart';
import 'package:farmvista/features/service/translation_services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/common/custom_Button.dart';
import '../../widgets/translated_text.dart';
import '../../widgets/translated_text_form_field.dart';
import 'forget_password.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _obscurePassword = true;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _translationService = TranslationService();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _translationService.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _translationService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) {
      setState(() {}); // Rebuild on language change
    }
  }

  Future<void> _loginUser() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showSnackBar('Please fill all fields', Colors.orange);
      return;
    }

    try {
      setState(() => _isLoading = true);

      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      _showSnackBar('Login successful', Colors.green);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      String message = 'Login failed';
      Color messageColor = Colors.red;

      // Handle different error codes
      switch (e.code) {
        case 'user-not-found':
          message = 'User not found. Please check your email or sign up.';
          messageColor = Colors.red;
          break;
        case 'wrong-password':
          message = 'Wrong password. Please try again.';
          messageColor = Colors.orange;
          break;
        case 'invalid-email':
          message = 'Invalid email address format.';
          messageColor = Colors.orange;
          break;
        case 'user-disabled':
          message = 'This account has been disabled.';
          messageColor = Colors.red;
          break;
        case 'too-many-requests':
          message = 'Too many attempts. Please try again later.';
          messageColor = Colors.orange;
          break;
        case 'invalid-credential':
          message = 'Invalid email or password. Please check your credentials.';
          messageColor = Colors.red;
          break;
        case 'network-request-failed':
          message = 'Network error. Please check your internet connection.';
          messageColor = Colors.orange;
          break;
        default:
          message = e.message ?? "Login failed. Please try again.";
          messageColor = Colors.red;
      }

      _showSnackBar(message, messageColor);
    } catch (e) {
      _showSnackBar('Something went wrong. Please try again.', Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSnackBar(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: color,
        duration: const Duration(seconds: 3),
        content: TranslatedText(
          msg,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SizedBox(
            height: double.infinity,
            width: double.infinity,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: const Image(
                image: AssetImage("assets/images/login_04.png"),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.3),
                  Colors.green.shade900.withValues(alpha: 0.7),
                ],
              ),
            ),
          ),

          /// Content
          Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo or Icon could go here
                    Icon(
                      Icons.eco,
                      size: 80,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                    const Gap(20),
                    TranslatedText(
                      "Welcome Back",
                      style: GoogleFonts.poppins(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: Colors.black26,
                            offset: Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    const Gap(10),
                    TranslatedText(
                      "Login to your account",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.white70,
                      ),
                    ),
                    const Gap(40),

                    Container(
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            spreadRadius: 2,
                          )
                        ],
                      ),
                      child: Column(
                        children: [
                          TranslatedTextFormField(
                            textColor: Colors.white,
                            controller: _emailController,
                            labelText: "Email",
                            labelColor: Colors.white,
                            keyboardType: TextInputType.emailAddress,
                            prefixIcon: const Icon(
                              CupertinoIcons.mail,
                              color: Colors.white70,
                            ),
                            
                          ),
                          const Gap(20),
                          TranslatedTextFormField(
                            textColor: Colors.white  ,
                            controller: _passwordController,
                            labelText: "Password",
                            labelColor: Colors.white,
                            obscureText: _obscurePassword,
                            prefixIcon: const Icon(
                              CupertinoIcons.lock,
                              color: Colors.white70,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? CupertinoIcons.eye
                                    : CupertinoIcons.eye_slash,
                                color: Colors.white70,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Gap(15),

                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ForgotPasswordScreen(),
                            ),
                          );
                        },
                        child: TranslatedText(
                          "Forget password?",
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.underline,
                            decorationColor: Colors.white54,
                          ),
                        ),
                      ),
                    ),

                    const Gap(40),

                    _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : _TranslatedLoginButton(onPressed: _loginUser),

                    const Gap(30),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TranslatedText(
                          "Don't have an account?",
                          style: GoogleFonts.poppins(color: Colors.white70),
                        ),
                        const Gap(5),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const SignUp(),
                              ),
                            );
                          },
                          child: TranslatedText(
                            "Sign Up",
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.underline,
                              decorationColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Gap(20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TranslatedLoginButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _TranslatedLoginButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 55,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: LinearGradient(
          colors: [Colors.green.shade600, Colors.green.shade800],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.4),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: TranslatedText(
          "Login",
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}
