import 'package:flutter/material.dart';
import 'package:transdelivery/theme/app_colors.dart';

class RegisterProgressBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;

  const RegisterProgressBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
  });

  @override
  Widget build(BuildContext context) {
    return LinearProgressIndicator(
      value: (currentPage + 1) / totalPages,
      backgroundColor: AppColors.navy,
      valueColor: AlwaysStoppedAnimation<Color>(
        Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
