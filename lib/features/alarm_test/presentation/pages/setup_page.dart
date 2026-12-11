import 'package:material_ui/material_ui.dart';

import '../../../../app/app.dart';
import '../../../../app/theme/app_theme.dart';

/// Tela 0a: permissoes, configuracao do teste e agendamento.
///
/// Esqueleto. O conteudo real chega na Etapa D.
class SetupPage extends StatelessWidget {
  const SetupPage({super.key});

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
              Text('ETAPA 0 · PROVA DE CONCEITO', style: AppText.eyebrowAccent),
              const SizedBox(height: AppSpacing.xs),
              Text('Teste de alarme', style: AppText.title),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Antes de cadastrar remédios, vamos garantir que o lembrete '
                'toca no seu celular.',
                style: AppText.body,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: AppSizes.primaryButtonHeight,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                  ),
                  onPressed: () => Navigator.of(
                    context,
                  ).pushNamed(AlarmPocApp.scheduledRoute),
                  child: Text('Agendar teste', style: AppText.labelLarge),
                ),
              ),
              const SizedBox(height: AppSpacing.screenBottom),
            ],
          ),
        ),
      ),
    );
  }
}
