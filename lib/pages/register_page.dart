import 'package:chat_app/services/auth/auth_service.dart';
import 'package:chat_app/components/my_button.dart';
import 'package:chat_app/components/my_text_field.dart';
import 'package:flutter/material.dart';

class RegisterPage extends StatelessWidget {
  final Function()? onTap;
  const RegisterPage({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final TextEditingController emailController = TextEditingController();
    final TextEditingController passwordController = TextEditingController();
    final TextEditingController confirmPassController = TextEditingController();
    final themeData = Theme.of(context).colorScheme;
    void register(BuildContext context) {
      final authServive = AuthService();
      if (confirmPassController.text.trim() == passwordController.text.trim()) {
        try {
          authServive.signUpWithEmailPassword(
            emailController.text.trim(),
            passwordController.text.trim(),
          );
        } catch (e) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(content: Text(e.toString())),
          );
        }
      } else {
        showDialog(
          context: context,
          builder: (context) =>
              AlertDialog(content: Text("Password dosen't match")),
        );
      }
    }

    return Scaffold(
      backgroundColor: themeData.surface,
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              //logo
              Icon(Icons.message, size: 60, color: themeData.primary),
              const SizedBox(height: 50),

              //message
              Text(
                "Let's create an account for you",
                style: TextStyle(color: themeData.primary, fontSize: 16),
              ),
              const SizedBox(height: 25),

              //Email TextField
              MyTextField(
                hintText: "Email",
                obscureText: false,
                controller: emailController,
              ),
              const SizedBox(height: 10),

              //password TextField
              MyTextField(
                hintText: "Password",
                obscureText: true,
                controller: passwordController,
              ),
              const SizedBox(height: 10),

              //password TextField
              MyTextField(
                hintText: "Confirm Password",
                obscureText: true,
                controller: confirmPassController,
              ),
              const SizedBox(height: 25),

              //Login Button
              MyButton(buttonText: "Register", onTap: () => register(context)),

              const SizedBox(height: 25),
              //Register now
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Already have an account? ",
                    style: TextStyle(color: themeData.primary),
                  ),
                  GestureDetector(
                    onTap: onTap,
                    child: Text(
                      "Login Now!",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: themeData.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
