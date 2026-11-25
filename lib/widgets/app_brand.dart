import 'package:flutter/material.dart';

class AppBrand extends StatelessWidget {
  const AppBrand({super.key, this.size = 80});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'RoomRent Manager logo',
        image: true,
        child: Image.asset('assets/branding/app_icon.png',
            width: size, height: size, fit: BoxFit.contain),
      );
}
