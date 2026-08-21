import 'package:flutter/material.dart';

class SaamayaErrorWidget extends StatelessWidget {
  final String error;

  const SaamayaErrorWidget({Key? key, required this.error}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(error, style: const TextStyle(color: Colors.red)),
        ],
      ),
    );
  }
}
