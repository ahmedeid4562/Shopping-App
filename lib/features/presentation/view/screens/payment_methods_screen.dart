import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  static const String _oldKey = 'payment_methods';

  // مفتاح لكل مستخدم
  final String _storageKey =
      '${_oldKey}_${FirebaseAuth.instance.currentUser?.uid ?? 'guest'}';

  List<Map<String, dynamic>> _methods = [];
  bool _isLoading = true;

  AppLocalizations get l => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    _loadMethods();
  }

  Future<void> _loadMethods() async {
    final prefs = await SharedPreferences.getInstance();
    var saved = prefs.getStringList(_storageKey);

    // نقل البيانات القديمة مرة واحدة
    if (saved == null && FirebaseAuth.instance.currentUser != null) {
      saved = prefs.getStringList(_oldKey);
      if (saved != null) {
        await prefs.setStringList(_storageKey, saved);
        await prefs.remove(_oldKey);
      }
    }

    if (!mounted) return;

    setState(() {
      _methods = (saved ?? [])
          .map((item) => Map<String, dynamic>.from(jsonDecode(item)))
          .toList();
      _isLoading = false;
    });
  }

  // بيعدّل الليستة ويضمن وجود بطاقة أساسية وبعدين يحفظ
  Future<void> _update(VoidCallback change) async {
    setState(() {
      change();
      if (_methods.isNotEmpty &&
          !_methods.any((item) => item['isDefault'] == true)) {
        _methods.first['isDefault'] = true;
      }
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, _methods.map(jsonEncode).toList());
  }

  Future<void> _showPaymentDialog({int? index}) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _PaymentDialog(
        method: index == null ? null : _methods[index],
        isFirst: _methods.isEmpty,
      ),
    );

    if (!mounted || result == null) return;

    await _update(() {
      if (result['isDefault'] == true) {
        for (final item in _methods) {
          item['isDefault'] = false;
        }
      }
      if (index == null) {
        _methods.add(result);
      } else {
        _methods[index] = result;
      }
    });
  }

  Future<void> _deleteMethod(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.deleteCard),
        content: Text(l.deletePaymentConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              l.deleteAction,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    await _update(() => _methods.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l.paymentMethods), centerTitle: true),
      floatingActionButton: _isLoading
          ? null
          : FloatingActionButton.extended(
              onPressed: _showPaymentDialog,
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(l.addCard),
            ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _methods.isEmpty
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(
                      Icons.credit_card_outlined,
                      size: 80,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.noPaymentMethods,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.addPaymentDescription,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: _methods.length,
              itemBuilder: (context, index) => _buildCard(index),
            ),
    );
  }

  // شكل بطاقة بنك
  Widget _buildCard(int index) {
    final method = _methods[index];
    final isDefault = method['isDefault'] == true;
    const white = TextStyle(color: Colors.white);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 8, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDefault
              ? const [AppColors.primaryColor, Color(0xFF7188FF)]
              : const [Color(0xFF2B3245), Color(0xFF4A5268)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.credit_card, color: Colors.white, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(isDefault ? l.defaultAddress : '', style: white),
              ),
              PopupMenuButton<String>(
                iconColor: Colors.white,
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      _showPaymentDialog(index: index);
                    case 'delete':
                      _deleteMethod(index);
                    case 'default':
                      _update(() {
                        for (var i = 0; i < _methods.length; i++) {
                          _methods[i]['isDefault'] = i == index;
                        }
                      });
                  }
                },
                itemBuilder: (_) => [
                  if (!isDefault)
                    PopupMenuItem(
                      value: 'default',
                      child: Text(l.setAsDefault),
                    ),
                  PopupMenuItem(value: 'edit', child: Text(l.edit)),
                  PopupMenuItem(value: 'delete', child: Text(l.deleteAction)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '•••• •••• •••• ${method['lastFour']}',
            textDirection: TextDirection.ltr,
            style: white.copyWith(fontSize: 20, letterSpacing: 2),
          ),
          const SizedBox(height: 16),
          Text('${method['name']}', style: white),
          const SizedBox(height: 4),
          Text(
            '${l.expires}: ${method['expiry']}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog({this.method, required this.isFirst});

  final Map<String, dynamic>? method;
  final bool isFirst;

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, dynamic> _values = {...?widget.method};
  late bool _isDefault = widget.method?['isDefault'] ?? widget.isFirst;

  Widget _field(
    String key,
    String label,
    IconData icon,
    String? Function(String) validate, {
    TextInputType? keyboardType,
    String? hint,
    List<TextInputFormatter>? formatters,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: _values[key]?.toString(),
        keyboardType: keyboardType,
        inputFormatters: formatters,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        validator: (value) => validate(value?.trim() ?? ''),
        onSaved: (value) => _values[key] = value!.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final isEditing = widget.method != null;

    return AlertDialog(
      title: Text(isEditing ? l.editPaymentMethod : l.addPaymentMethod),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 4),
              _field(
                'name',
                l.cardholderName,
                Icons.person_outline,
                (value) => value.isEmpty ? l.enterCardholderName : null,
              ),
              _field(
                'lastFour',
                l.lastFourDigits,
                Icons.credit_card,
                (value) => RegExp(r'^\d{4}$').hasMatch(value)
                    ? null
                    : l.enterExactlyFourDigits,
                keyboardType: TextInputType.number,
                formatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
              ),
              _field(
                'expiry',
                l.expiryDate,
                Icons.calendar_month,
                (value) => RegExp(r'^(0[1-9]|1[0-2])/\d{2}$').hasMatch(value)
                    ? null
                    : l.useMmYyFormat,
                keyboardType: TextInputType.datetime,
                hint: 'MM/YY',
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.setAsDefault),
                value: _isDefault,
                activeColor: AppColors.primaryColor,
                onChanged: (value) {
                  setState(() => _isDefault = value ?? false);
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryColor,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            _formKey.currentState!.save();
            Navigator.pop(context, {..._values, 'isDefault': _isDefault});
          },
          child: Text(isEditing ? l.saveChanges : l.addCard),
        ),
      ],
    );
  }
}