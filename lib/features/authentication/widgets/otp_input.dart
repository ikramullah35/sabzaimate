import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';

/// Six-box OTP input.
///
/// A single invisible [TextField] drives the boxes so paste, backspace and
/// platform keyboards behave exactly as users expect.
class OtpInput extends StatelessWidget {
  const OtpInput({
    super.key,
    required this.controller,
    required this.focusNode,
    this.length = 6,
    this.hasError = false,
    this.enabled = true,
    this.onChanged,
    this.onCompleted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final bool hasError;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        const double gap = 8;
        final double rawWidth =
            (constraints.maxWidth - gap * (length - 1)) / length;
        final double boxWidth = rawWidth.clamp(34.0, 58.0);
        final double boxHeight = boxWidth * 1.16;

        return SizedBox(
          height: boxHeight,
          child: Stack(
            children: [
              Center(
                child: AnimatedBuilder(
                  animation: controller,
                  builder: (BuildContext context, Widget? child) {
                    return AnimatedBuilder(
                      animation: focusNode,
                      builder: (BuildContext context, Widget? child) {
                        final String text = controller.text;
                        final int activeIndex = text.length >= length
                            ? length - 1
                            : text.length;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List<Widget>.generate(length, (int i) {
                            final String character =
                                i < text.length ? text[i] : '';
                            final bool active =
                                focusNode.hasFocus && i == activeIndex;
                            return Padding(
                              padding: EdgeInsets.only(
                                right: i == length - 1 ? 0 : gap,
                              ),
                              child: _OtpBox(
                                width: boxWidth,
                                height: boxHeight,
                                character: character,
                                active: active,
                                hasError: hasError,
                              ),
                            );
                          }),
                        );
                      },
                    );
                  },
                ),
              ),
              Positioned.fill(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  enabled: enabled,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(length),
                  ],
                  showCursor: false,
                  enableInteractiveSelection: false,
                  cursorColor: Colors.transparent,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const <String>[AutofillHints.oneTimeCode],
                  style: const TextStyle(
                    color: Colors.transparent,
                    fontSize: 1,
                    height: 1,
                  ),
                  decoration: const InputDecoration(
                    counterText: '',
                    filled: false,
                    isCollapsed: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                  ),
                  onChanged: (String value) {
                    onChanged?.call(value);
                    if (value.length == length) {
                      onCompleted?.call(value);
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OtpBox extends StatelessWidget {
  const _OtpBox({
    required this.width,
    required this.height,
    required this.character,
    required this.active,
    required this.hasError,
  });

  final double width;
  final double height;
  final String character;
  final bool active;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final Color borderColor;
    if (hasError) {
      borderColor = AppColors.error;
    } else if (active) {
      borderColor = AppColors.primary;
    } else if (character.isNotEmpty) {
      borderColor = AppColors.primary.withValues(alpha: 0.45);
    } else {
      borderColor = AppColors.border;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: hasError
            ? AppColors.errorSurface
            : active
            ? AppColors.lightGreen
            : AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderColor,
          width: active || hasError ? 1.8 : 1.2,
        ),
        boxShadow: active && !hasError
            ? [
                BoxShadow(
                  color: AppColors.primaryShadow(0.16),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: character.isNotEmpty
          ? Text(
              character,
              style: TextStyle(
                fontSize: width * 0.44,
                fontWeight: FontWeight.w800,
                color: hasError ? AppColors.error : AppColors.darkText,
              ),
            )
          : active
          ? Container(
              width: 2,
              height: height * 0.36,
              decoration: BoxDecoration(
                color: hasError ? AppColors.error : AppColors.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            )
          : null,
    );
  }
}
