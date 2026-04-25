import 'dart:developer' as Logger;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_colors.dart';
import '../services/country_service.dart';

class CurrencySelectorSheet extends ConsumerStatefulWidget {
  final Function(String) onCurrencySelected;
  final List<Map<String, dynamic>> allCountryCurrencies;
  const CurrencySelectorSheet({
    super.key,
    required this.onCurrencySelected,
    required this.allCountryCurrencies,
  });

  @override
  ConsumerState<CurrencySelectorSheet> createState() =>
      _CurrencySelectorSheetState();
}

class _CurrencySelectorSheetState extends ConsumerState<CurrencySelectorSheet> {
  String _searchQuery = "";
  late TextEditingController _searchController;

  @override
  void initState() {
    _searchController = TextEditingController();
    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    print("allcountrycurrencies : ${widget.allCountryCurrencies}");

    final filteredList = widget.allCountryCurrencies.where((currency) {
      final name = currency['name'].toString().toLowerCase();
      final code = currency['code'].toString().toLowerCase();
      final query = _searchQuery.toLowerCase();

      return name.contains(query) || code.contains(query);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade800,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              selectAllOnFocus: true,
              style: TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Search country or currency code",
                hintStyle: TextStyle(color: Colors.grey.shade600),
                prefixIcon: Icon(Icons.search, color: Colors.cyanAccent),
                filled: true,
                fillColor: Colors.black45,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.all(16.0),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),

            const SizedBox(height: 16),
            Expanded(
              child: filteredList.isEmpty
                  ? const Center(
                      child: Text(
                        "No currencies found",
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filteredList.length,
                      itemBuilder: (BuildContext context, int index) {
                        final currency = filteredList[index];
                        return _buildCurrencyOption(
                          currency["code"]!,
                          currency["name"]!,
                          currency["flag"]!,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrencyOption(String code, String name, String flag) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.background,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.secondary, width: 2),
        ),
        child: Center(child: Text(flag, style: TextStyle(fontSize: 24))),
      ),
      title: Text(
        code,
        style: TextStyle(
          color: AppColors.textMain,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
      subtitle: Text(
        name,
        style: TextStyle(
          color: AppColors.textMuted,
          fontSize: 10,
          letterSpacing: 1.0,
        ),
      ),
      onTap: () => widget.onCurrencySelected(code),
    );
  }
}
