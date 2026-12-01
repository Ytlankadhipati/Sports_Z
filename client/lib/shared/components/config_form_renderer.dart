import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Reusable dynamic form renderer for sport configurations and dynamic schemas.
///
/// Owned by M2 (Shared Flutter Foundation).
/// Supports schema-driven field definitions without hardcoding specific sports.
///
/// Supported field types:
/// - `select` (single selection dropdown)
/// - `text` (single-line or multi-line text input)
/// - `number` (numeric input with optional min, max, unit)
/// - `boolean` (switch toggle)
/// - `multiselect` (multi-selection filter chips)
class ConfigFormRenderer extends StatefulWidget {
  const ConfigFormRenderer({
    super.key,
    required this.fields,
    this.initialValues = const {},
    this.fieldErrors = const {},
    this.onChanged,
    this.loading = false,
    this.errorMessage,
    this.onRetry,
    this.readOnly = false,
  });

  /// The list of dynamic field definitions from sport configuration.
  final List<Map<String, dynamic>> fields;

  /// Existing saved values to prepopulate the form.
  final Map<String, dynamic> initialValues;

  /// Field-level validation errors from API or client validation.
  /// Keys can be simple field keys (e.g. `batting_style`) or full paths (`attributes.batting_style`).
  final Map<String, String> fieldErrors;

  /// Callback emitted whenever any form field value changes.
  final ValueChanged<Map<String, dynamic>>? onChanged;

  /// Whether the configuration is currently loading.
  final bool loading;

  /// Error message to display if configuration failed to load.
  final String? errorMessage;

  /// Callback to retry loading configuration.
  final VoidCallback? onRetry;

  /// Whether the form is read-only.
  final bool readOnly;

  @override
  State<ConfigFormRenderer> createState() => ConfigFormRendererState();
}

class ConfigFormRendererState extends State<ConfigFormRenderer> {
  final _formKey = GlobalKey<FormState>();
  late Map<String, dynamic> _values;
  final Map<String, TextEditingController> _textControllers = {};

  @override
  void initState() {
    super.initState();
    _initValues();
  }

  @override
  void didUpdateWidget(ConfigFormRenderer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fields != widget.fields ||
        oldWidget.initialValues != widget.initialValues) {
      _disposeControllers();
      _initValues();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    for (final controller in _textControllers.values) {
      controller.dispose();
    }
    _textControllers.clear();
  }

  void _initValues() {
    _values = {};
    for (final field in widget.fields) {
      final key = field['key']?.toString();
      if (key == null || key.isEmpty) continue;

      dynamic val;
      if (widget.initialValues.containsKey(key)) {
        val = widget.initialValues[key];
      } else if (field.containsKey('default')) {
        val = field['default'];
      }

      final type = field['type']?.toString().toLowerCase() ?? 'text';
      if (type == 'boolean') {
        val = val == true;
      } else if (type == 'multiselect') {
        val = val is List ? List<String>.from(val) : <String>[];
      } else if (type == 'number') {
        val = val != null ? num.tryParse(val.toString()) : null;
      }

      if (val != null) {
        _values[key] = val;
      }

      // Initialize text editing controller for text and number inputs
      if (type == 'text' || type == 'number') {
        _textControllers[key] = TextEditingController(
          text: val != null ? val.toString() : '',
        );
      }
    }
  }

  /// Validates all fields in the dynamic form.
  bool validate() {
    return _formKey.currentState?.validate() ?? true;
  }

  /// Returns the current structured values of visible fields.
  Map<String, dynamic> getValues() {
    final result = <String, dynamic>{};
    for (final field in widget.fields) {
      final key = field['key']?.toString();
      if (key == null || key.isEmpty) continue;
      if (!_isFieldVisible(field)) continue;

      if (_values.containsKey(key)) {
        result[key] = _values[key];
      }
    }
    return result;
  }

  void _onFieldValueChanged(String key, dynamic value) {
    setState(() {
      if (value == null) {
        _values.remove(key);
      } else {
        _values[key] = value;
      }
    });
    widget.onChanged?.call(getValues());
  }

  bool _isFieldVisible(Map<String, dynamic> field) {
    final conditional = field['conditional'];
    if (conditional is! Map) return true;

    final dependsOn = (conditional['depends_on'] ?? conditional['field'])
        ?.toString();
    if (dependsOn == null || dependsOn.isEmpty) return true;

    final parentValue = _values[dependsOn]?.toString();

    if (conditional.containsKey('equals')) {
      final expected = conditional['equals']?.toString();
      return parentValue == expected;
    }

    if (conditional.containsKey('value')) {
      final expected = conditional['value']?.toString();
      return parentValue == expected;
    }

    if (conditional.containsKey('in') && conditional['in'] is List) {
      final list = (conditional['in'] as List)
          .map((e) => e.toString())
          .toList();
      return list.contains(parentValue);
    }

    return true;
  }

  String? _findFieldError(String key) {
    return widget.fieldErrors[key] ??
        widget.fieldErrors['attributes.$key'] ??
        widget.fieldErrors['sports.$key'];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Loading sport fields…',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (widget.errorMessage != null) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.errorMessage!,
                style: AppTypography.bodySmall.copyWith(color: AppColors.error),
              ),
            ),
            if (widget.onRetry != null) ...[
              const SizedBox(width: 8),
              TextButton(
                onPressed: widget.onRetry,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppColors.gold,
                ),
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      );
    }

    if (widget.fields.isEmpty) {
      return const SizedBox.shrink();
    }

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final field in widget.fields)
            if (_isFieldVisible(field)) _buildField(field),
        ],
      ),
    );
  }

  Widget _buildField(Map<String, dynamic> field) {
    final key = field['key']?.toString() ?? '';
    final type = field['type']?.toString().toLowerCase() ?? 'text';
    final label = field['label']?.toString() ?? key;
    final isRequired = field['required'] == true;
    final helpText = field['help_text']?.toString();
    final apiError = _findFieldError(key);

    if (type == 'boolean') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBooleanField(field, key),
            if (apiError != null && apiError.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: Text(
                  apiError,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.error,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              if (isRequired)
                Text(
                  ' *',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              if (!isRequired)
                Text(
                  ' (Optional)',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          if (helpText != null && helpText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 6),
              child: Text(
                helpText,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            const SizedBox(height: 6),
          _buildInputByType(type, field, key, isRequired, apiError),
          if (apiError != null && apiError.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text(
                apiError,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.error,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInputByType(
    String type,
    Map<String, dynamic> field,
    String key,
    bool isRequired,
    String? apiError,
  ) {
    switch (type) {
      case 'select':
        return _buildSelectField(field, key, isRequired, apiError);
      case 'number':
        return _buildNumberField(field, key, isRequired, apiError);
      case 'boolean':
        return _buildBooleanField(field, key);
      case 'multiselect':
        return _buildMultiselectField(field, key, isRequired);
      case 'text':
      default:
        return _buildTextField(field, key, isRequired, apiError);
    }
  }

  Widget _buildSelectField(
    Map<String, dynamic> field,
    String key,
    bool isRequired,
    String? apiError,
  ) {
    final rawOptions = field['options'] is List ? field['options'] as List : [];
    final options = rawOptions.map((e) => e.toString()).toList();
    final currentValue = _values[key]?.toString();

    return DropdownButtonFormField<String>(
      initialValue: options.contains(currentValue) ? currentValue : null,
      decoration: _inputDecoration(
        hint: 'Select ${field['label'] ?? key}',
        hasError: apiError != null,
      ),
      items: options
          .map(
            (opt) => DropdownMenuItem<String>(
              value: opt,
              child: Text(opt, style: AppTypography.bodyMedium),
            ),
          )
          .toList(),
      onChanged: widget.readOnly
          ? null
          : (val) => _onFieldValueChanged(key, val),
      validator: (val) {
        if (isRequired && (val == null || val.trim().isEmpty)) {
          return 'Please select ${field['label'] ?? key}.';
        }
        return null;
      },
    );
  }

  Widget _buildTextField(
    Map<String, dynamic> field,
    String key,
    bool isRequired,
    String? apiError,
  ) {
    final controller = _textControllers[key] ??= TextEditingController(
      text: _values[key]?.toString() ?? '',
    );
    final maxLines = field['multiline'] == true ? 3 : 1;

    return TextFormField(
      controller: controller,
      readOnly: widget.readOnly,
      maxLines: maxLines,
      decoration: _inputDecoration(
        hint: field['hint']?.toString() ?? 'Enter ${field['label'] ?? key}',
        hasError: apiError != null,
      ),
      onChanged: (val) =>
          _onFieldValueChanged(key, val.trim().isEmpty ? null : val.trim()),
      validator: (val) {
        if (isRequired && (val == null || val.trim().isEmpty)) {
          return '${field['label'] ?? key} is required.';
        }
        return null;
      },
    );
  }

  Widget _buildNumberField(
    Map<String, dynamic> field,
    String key,
    bool isRequired,
    String? apiError,
  ) {
    final controller = _textControllers[key] ??= TextEditingController(
      text: _values[key]?.toString() ?? '',
    );
    final unit = field['unit']?.toString();
    final min = field['min'] != null
        ? num.tryParse(field['min'].toString())
        : null;
    final max = field['max'] != null
        ? num.tryParse(field['max'].toString())
        : null;

    return TextFormField(
      controller: controller,
      readOnly: widget.readOnly,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      decoration: _inputDecoration(
        hint: field['hint']?.toString() ?? 'Enter number',
        suffixText: unit,
        hasError: apiError != null,
      ),
      onChanged: (val) {
        if (val.trim().isEmpty) {
          _onFieldValueChanged(key, null);
        } else {
          final parsed = num.tryParse(val.trim());
          _onFieldValueChanged(key, parsed);
        }
      },
      validator: (val) {
        if (isRequired && (val == null || val.trim().isEmpty)) {
          return '${field['label'] ?? key} is required.';
        }
        if (val != null && val.trim().isNotEmpty) {
          final n = num.tryParse(val.trim());
          if (n == null) return 'Must be a valid number.';
          if (min != null && n < min) return 'Minimum value is $min.';
          if (max != null && n > max) return 'Maximum value is $max.';
        }
        return null;
      },
    );
  }

  Widget _buildBooleanField(Map<String, dynamic> field, String key) {
    final isChecked = _values[key] == true;
    final helpText = field['help_text']?.toString();

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: SwitchListTile.adaptive(
          value: isChecked,
          activeThumbColor: AppColors.gold,
          title: Text(
            field['label']?.toString() ?? key,
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: helpText != null && helpText.isNotEmpty
              ? Text(helpText, style: AppTypography.bodySmall)
              : null,
          onChanged: widget.readOnly
              ? null
              : (val) => _onFieldValueChanged(key, val),
        ),
      ),
    );
  }

  Widget _buildMultiselectField(
    Map<String, dynamic> field,
    String key,
    bool isRequired,
  ) {
    final rawOptions = field['options'] is List ? field['options'] as List : [];
    final options = rawOptions.map((e) => e.toString()).toList();
    final selectedList = List<String>.from(
      _values[key] is List ? _values[key] as List : [],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((opt) {
            final isSelected = selectedList.contains(opt);
            return FilterChip(
              label: Text(opt),
              selected: isSelected,
              selectedColor: AppColors.lightGold,
              checkmarkColor: AppColors.deepAccent,
              labelStyle: AppTypography.bodySmall.copyWith(
                color: isSelected
                    ? AppColors.deepAccent
                    : AppColors.textPrimary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? AppColors.gold : AppColors.border,
                ),
              ),
              onSelected: widget.readOnly
                  ? null
                  : (selected) {
                      final updated = List<String>.from(selectedList);
                      if (selected) {
                        updated.add(opt);
                      } else {
                        updated.remove(opt);
                      }
                      _onFieldValueChanged(key, updated);
                    },
            );
          }).toList(),
        ),
        if (isRequired && selectedList.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              'Select at least one option.',
              style: AppTypography.bodySmall.copyWith(color: AppColors.error),
            ),
          ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    String? hint,
    String? suffixText,
    bool hasError = false,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTypography.bodyMedium.copyWith(color: AppColors.textMuted),
      suffixText: suffixText,
      suffixStyle: AppTypography.bodyMedium.copyWith(
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w600,
      ),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: hasError ? AppColors.error : AppColors.border,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: hasError ? AppColors.error : AppColors.border,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: hasError ? AppColors.error : AppColors.gold,
          width: 1.8,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error),
      ),
    );
  }
}
