import 'package:flutter/material.dart';
import 'package:transdelivery/core/resources/app_strings.dart';
import 'package:transdelivery/screens/register_restaurante/register_restaurante_controller.dart';
import 'package:transdelivery/screens/widgets/register_field.dart';
import 'package:transdelivery/screens/widgets/register_section_title.dart';

class Step2Restaurante extends StatelessWidget {
  const Step2Restaurante({super.key, required this.controller});

  final RegisterRestauranteController controller;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: controller.formKey2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const RegisterSectionTitle(
              title: AppStrings.dadosEstabelecimento,
              useMedium: true,
            ),
            const SizedBox(height: 4),
            const Text(AppStrings.etapa2de7),
            const SizedBox(height: 20),
            RegisterField(
              controller: controller.razaoSocialController,
              label: AppStrings.razaoSocial,
              icon: Icons.business_outlined,
            ),
            const SizedBox(height: 16),
            RegisterField(
              controller: controller.cnpjController,
              label: AppStrings.cnpj,
              icon: Icons.badge_outlined,
              keyboardType: TextInputType.number,
              inputFormatters: [controller.cnpjMask],
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return AppStrings.informeCnpj;
                }
                if (value.replaceAll(RegExp(r'\D'), '').length != 14) {
                  return AppStrings.cnpjInvalido;
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: controller.tipoNegocioSelecionado,
              decoration: InputDecoration(
                labelText: AppStrings.tipoNegocio,
                prefixIcon: const Icon(Icons.category_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              items: controller.tiposNegocio
                  .map(
                    (tipo) => DropdownMenuItem(value: tipo, child: Text(tipo)),
                  )
                  .toList(),
              onChanged: controller.setTipoNegocio,
              validator: (_) => controller.tipoNegocioSelecionado == null
                  ? AppStrings.informeTipoNegocio
                  : null,
            ),
            const SizedBox(height: 16),
            RegisterField(
              controller: controller.telefoneController,
              label: AppStrings.telefone,
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              inputFormatters: [controller.telefoneMask],
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return AppStrings.informeTelefone;
                }
                final digits = value.replaceAll(RegExp(r'\D'), '');
                if (digits.length < 10 || digits.length > 11) {
                  return AppStrings.telefoneInvalido;
                }
                return null;
              },
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: controller.prevPage,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text(AppStrings.voltar),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => controller.nextPage(controller.formKey2),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text(AppStrings.proximo),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
