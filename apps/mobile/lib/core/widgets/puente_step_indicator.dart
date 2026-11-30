import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// 3-step onboarding progress indicator (pink filled dots + connected bars).
class PuenteStepIndicator extends StatelessWidget {
  const PuenteStepIndicator({
    super.key,
    required this.currentStep,
    this.totalSteps = 3,
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    const inactiveColor = Color(0xFF2B289B);

    return SizedBox(
      width: 114,
      height: 18,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(totalSteps * 2 - 1, (index) {
          if (index.isEven) {
            final stepIndex = (index ~/ 2) + 1;
            final isDone = stepIndex <= currentStep;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone ? AppColors.brandPink : inactiveColor,
              ),
            );
          } else {
            final barIndex = (index ~/ 2) + 1;
            final isDone = barIndex < currentStep;
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 4,
                color: isDone ? AppColors.brandPink : inactiveColor,
              ),
            );
          }
        }),
      ),
    );
  }
}
