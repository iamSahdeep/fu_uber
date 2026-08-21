import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../theme/app_colors.dart';

class SaamayaLoader extends StatelessWidget {
  final double size;

  const SaamayaLoader({Key? key, this.size = 50.0}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SpinKitFadingCircle(
        color: AppColors.secondary,
        size: size,
      ),
    );
  }
}
