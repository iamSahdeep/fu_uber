import 'package:flutter/material.dart';

class SaamayaBadge extends StatelessWidget {
  final String label;
  final Color color;

  const SaamayaBadge({
    Key? key,
    required this.label,
    this.color = Colors.orange,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 12.0, fontWeight: FontWeight.bold),
      ),
    );
  }
}
