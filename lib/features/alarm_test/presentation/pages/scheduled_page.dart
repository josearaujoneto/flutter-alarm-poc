import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';

/// Tela 0b: contagem regressiva, resposta da pessoa e historico.
///
/// Esqueleto. O conteudo real chega na Etapa E.
class ScheduledPage extends StatelessWidget {
  const ScheduledPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text('Teste agendado', style: AppText.titleSmall),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(AppRadius.xlarge),
                ),
                child: Column(
                  children: [
                    Text(
                      'ALARME TOCA EM',
                      style: AppText.eyebrow.copyWith(
                        color: AppColors.surface.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text('--:--', style: AppText.countdown),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
