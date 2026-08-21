import 'package:flutter/material.dart';

class SaamayaAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  const SaamayaAppBar({Key? key, required this.title}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      centerTitle: true,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
