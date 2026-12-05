import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';
import 'package:fihirana/core/design_system/components/app_controls.dart';
import 'package:fihirana/core/localization/language_controller.dart';
import 'localization_extension.dart';

/// The language sheet.
///
/// It is a sheet like every other: the theme's stock, the sheet's own corner,
/// a grab tab in the rule colour. Rows are cards on the second paper step, and
/// the chosen language carries the accent — a role, not a colour read from the
/// controller, so the sheet follows the theme the app built.
class SimpleLanguagePicker extends StatelessWidget {
  const SimpleLanguagePicker({super.key});

  /// Method to show the language picker as a bottom sheet.
  static void showLanguagePicker(BuildContext context) {
    showAppSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return const SimpleLanguagePicker();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageController = Get.find<LanguageController>();
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;

    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        color: s.paper,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppScale.radiusSheet)),
        border: Border(
          top: BorderSide(color: s.rule, width: AppScale.ruleHair),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(
                  top: AppScale.space12, bottom: AppScale.space8),
              width: AppScale.space40,
              height: AppScale.space4,
              decoration: BoxDecoration(
                color: s.ruleFirm,
                borderRadius: BorderRadius.circular(AppScale.radiusPill),
              ),
            ),
          ),
          // Title
          Padding(
            padding: const EdgeInsets.fromLTRB(AppScale.gutter, AppScale.space8,
                AppScale.gutter, AppScale.space16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.language_rounded,
                    size: AppScale.iconLg, color: s.accent),
                const SizedBox(width: AppScale.space12),
                Text(
                  context.translate((l) => l.language),
                  style: type.headlineSmall,
                ),
              ],
            ),
          ),
          // Language list
          Expanded(
            child: Obx(() {
              final locales = languageController.supportedLocales;
              return ListView.builder(
                key: const PageStorageKey('language_picker_list'),
                // The sheet stops at the physical edge of the phone: the last
                // option has to clear the home indicator.
                padding: EdgeInsets.fromLTRB(AppScale.gutter, 0, AppScale.gutter,
                    AppScale.space16 + MediaQuery.paddingOf(context).bottom),
                itemCount: locales.length,
                itemBuilder: (context, index) {
                  final locale = locales[index];
                  final isSelected =
                      languageController.isCurrentLocale(locale);
                  final languageName =
                      languageController.getLanguageName(locale);
                  final languageFlag =
                      languageController.getLanguageFlag(locale);

                  return Container(
                    margin: const EdgeInsets.only(bottom: AppScale.space12),
                    decoration: BoxDecoration(
                      color: isSelected ? s.accentSoft : s.paper2,
                      borderRadius: BorderRadius.circular(AppScale.radiusRow),
                      border: Border.all(
                        color: isSelected ? s.accent : s.rule,
                        width: AppScale.ruleHair,
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppScale.radiusRow),
                        onTap: () => languageController.changeLanguage(locale),
                        child: Padding(
                          padding: const EdgeInsets.all(AppScale.space16),
                          child: Row(
                            children: [
                              Text(languageFlag, style: type.headlineSmall),
                              const SizedBox(width: AppScale.space16),
                              Expanded(
                                child: Text(
                                  languageName,
                                  style: isSelected
                                      ? type.titleMedium?.copyWith(
                                          color: s.accent,
                                          fontWeight: FontWeight.w700)
                                      : type.titleMedium,
                                ),
                              ),
                              if (isSelected)
                                Icon(Icons.check_circle_rounded,
                                    size: AppScale.iconMd, color: s.accent),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
