import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopping_app/core/constants/app_colors.dart';
import 'package:shopping_app/l10n/app_localizations.dart';

class MyAddressesScreen extends StatefulWidget {
  const MyAddressesScreen({super.key});

  @override
  State<MyAddressesScreen> createState() => _MyAddressesScreenState();
}

class _MyAddressesScreenState extends State<MyAddressesScreen> {
  static const String _oldKey = 'user_addresses';

  // مفتاح لكل مستخدم عشان العناوين ما تظهرش لحساب تاني
  final String _storageKey =
      '${_oldKey}_${FirebaseAuth.instance.currentUser?.uid ?? 'guest'}';

  List<Map<String, dynamic>> _addresses = [];
  bool _isLoading = true;
  bool _isDialogOpen = false;

  AppLocalizations get l => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  Future<void> _loadAddresses() async {
    final prefs = await SharedPreferences.getInstance();
    var saved = prefs.getStringList(_storageKey);

    // نقل العناوين القديمة مرة واحدة للمستخدم الحالي
    if (saved == null && FirebaseAuth.instance.currentUser != null) {
      saved = prefs.getStringList(_oldKey);
      if (saved != null) {
        await prefs.setStringList(_storageKey, saved);
        await prefs.remove(_oldKey);
      }
    }

    if (!mounted) return;

    setState(() {
      _addresses = (saved ?? [])
          .map((item) => Map<String, dynamic>.from(jsonDecode(item)))
          .toList();
      _isLoading = false;
    });
  }

  Future<void> _saveAddresses() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _storageKey,
      _addresses.map(jsonEncode).toList(),
    );
  }

  Future<void> _showAddressDialog({int? index}) async {
    if (_isDialogOpen) return;
    _isDialogOpen = true;

    try {
      final address = index == null ? null : _addresses[index];

      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => AddressDialog(
          address: address,
          initiallyDefault:
              address?['isDefault'] as bool? ?? _addresses.isEmpty,
        ),
      );

      if (!mounted || result == null) return;

      setState(() {
        if (result['isDefault'] == true) {
          for (final item in _addresses) {
            item['isDefault'] = false;
          }
        }

        if (index == null) {
          _addresses.add(result);
        } else {
          _addresses[index] = result;
        }

        _ensureDefault();
      });

      await _saveAddresses();
    } finally {
      _isDialogOpen = false;
    }
  }

  // لازم دايمًا يكون فيه عنوان أساسي واحد
  void _ensureDefault() {
    if (_addresses.isNotEmpty &&
        !_addresses.any((item) => item['isDefault'] == true)) {
      _addresses.first['isDefault'] = true;
    }
  }

  Future<void> _deleteAddress(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.deleteAddressTitle),
        content: Text(l.deleteAddressConfirmation),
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

    setState(() {
      _addresses.removeAt(index);
      _ensureDefault();
    });

    await _saveAddresses();
  }

  Future<void> _setDefault(int index) async {
    setState(() {
      for (var i = 0; i < _addresses.length; i++) {
        _addresses[i]['isDefault'] = i == index;
      }
    });

    await _saveAddresses();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l.myAddresses), centerTitle: true),
      floatingActionButton: _isLoading
          ? null
          : FloatingActionButton.extended(
              onPressed: _showAddressDialog,
              backgroundColor: AppColors.primaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(l.addAddress),
            ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _addresses.isEmpty
          ? _buildEmptyState(colors)
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: _addresses.length,
              itemBuilder: (context, index) => _buildCard(index, colors),
            ),
    );
  }

  Widget _buildEmptyState(ColorScheme colors) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            CircleAvatar(
              radius: 55,
              backgroundColor: AppColors.primaryColor.withValues(alpha: 0.1),
              child: const Icon(
                Icons.location_on_outlined,
                size: 55,
                color: AppColors.primaryColor,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l.noAddressesYet,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              l.addAddressDescription,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(int index, ColorScheme colors) {
    final address = _addresses[index];
    final name = address['name'].toString();
    final isDefault = address['isDefault'] == true;
    final isHome = name.toLowerCase() == 'home' || name == l.homeAddress;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isDefault ? AppColors.primaryColor : colors.outlineVariant,
          width: isDefault ? 1.6 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 4, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: AppColors.primaryColor.withValues(alpha: 0.1),
              child: Icon(
                isHome ? Icons.home_outlined : Icons.location_on_outlined,
                color: AppColors.primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (isDefault) ...[
                    const SizedBox(height: 4),
                    Text(
                      l.defaultAddress,
                      style: const TextStyle(
                        color: AppColors.primaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    '${address['street']}\n${address['city']}\n'
                    '${address['phone']}',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'edit':
                    _showAddressDialog(index: index);
                  case 'delete':
                    _deleteAddress(index);
                  case 'default':
                    _setDefault(index);
                }
              },
              itemBuilder: (_) => [
                if (!isDefault)
                  PopupMenuItem(
                    value: 'default',
                    child: Text(l.setAsDefaultAddress),
                  ),
                PopupMenuItem(value: 'edit', child: Text(l.editAddress)),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    l.deleteAction,
                    style: const TextStyle(color: Colors.red),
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

class AddressDialog extends StatefulWidget {
  const AddressDialog({
    super.key,
    this.address,
    required this.initiallyDefault,
  });

  final Map<String, dynamic>? address;
  final bool initiallyDefault;

  @override
  State<AddressDialog> createState() => _AddressDialogState();
}

class _AddressDialogState extends State<AddressDialog> {
  final _formKey = GlobalKey<FormState>();
  late bool _isDefault = widget.initiallyDefault;
  late final Map<String, dynamic> _values = {...?widget.address};

  AppLocalizations get l => AppLocalizations.of(context)!;

  void _submit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    form.save();
    Navigator.pop(context, {..._values, 'isDefault': _isDefault});
  }

  Widget _field(
    String key,
    String label,
    IconData icon, {
    String? hint,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: _values[key]?.toString(),
        keyboardType: keyboardType,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        validator: (value) => value == null || value.trim().isEmpty
            ? l.addressFieldRequired
            : null,
        onSaved: (value) => _values[key] = value!.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.address != null;

    return AlertDialog(
      title: Text(isEditing ? l.editAddress : l.addNewAddress),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 4),
              _field(
                'name',
                l.addressName,
                Icons.label_outline,
                hint: l.addressNameHint,
              ),
              _field(
                'phone',
                l.phoneNumber,
                Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
              _field('city', l.city, Icons.location_city_outlined),
              _field('street', l.streetAddress, Icons.signpost_outlined),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.setAsDefaultAddress),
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
          onPressed: _submit,
          child: Text(isEditing ? l.saveChanges : l.addAddress),
        ),
      ],
    );
  }
}