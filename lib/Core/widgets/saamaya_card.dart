import 'package:flutter/material.dart';

class SaamayaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SaamayaCard({
    Key? key,
    required this.child,
    this.padding = const EdgeInsets.all(16.0),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}
