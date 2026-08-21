import 'package:flutter/material.dart';

class PinInputWidget extends StatelessWidget {
  final TextEditingController controller;
  final int length;

  const PinInputWidget({
    Key? key,
    required this.controller,
    this.length = 4,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: TextField(
        controller: controller,
        obscureText: true,
        keyboardType: TextInputType.number,
        maxLength: length,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, letterSpacing: 16),
        decoration: const InputDecoration(
          counterText: "",
          border: UnderlineInputBorder(),
        ),
      ),
    );
  }
}
