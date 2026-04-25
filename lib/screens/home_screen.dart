import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_swift/controllers/home_controller.dart';
import 'package:flutter_swift/core/app_colors.dart';
import 'package:flutter_swift/screens/scanner_screen.dart';
import 'package:flutter_swift/widgets/currency_selector_sheet.dart';
import 'package:flutter_swift/widgets/pulse_dot.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showCurrencySelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return CurrencySelectorSheet(
          onCurrencySelected: (newCurrency) async {
            await ref
                .read(homeControllerProvider.notifier)
                .updateBaseCurrency(newCurrency);
            if (mounted) {
              Navigator.pop(context);
            }
          },
          allCountryCurrencies:
              ref.watch(homeControllerProvider).value?.allCountryCurrencies ??
              [],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: homeState.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (error, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "SYSTEM FAILURE: $error",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.refresh(homeControllerProvider),
                  child: const Text("RETRY"),
                ),
              ],
            ),
          ),
          data: (state) => Column(
            children: [
              _buildHeader(context, state.location),
              Container(height: 1, color: Colors.white.withOpacity(0.05)),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildPrimaryInput(state),
                      const SizedBox(height: 32),
                      _buildExchangeSection(state),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String location) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  border: Border.all(color: AppColors.primary),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(color: AppColors.primaryGlow, blurRadius: 10),
                  ],
                ),
                child: Row(
                  children: [
                    const PulseDot(),
                    const SizedBox(width: 8),
                    Text(
                      location.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [AppColors.textMain, AppColors.primary],
                ).createShader(bounds),
                child: const Text(
                  "NEONNOMAD",
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.0,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ScannerScreen()),
              );
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.secondary),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(color: AppColors.secondaryGlow, blurRadius: 15),
                ],
              ),
              child: const Icon(
                Icons.qr_code_scanner,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryInput(state) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: const Border(
          left: BorderSide(color: AppColors.primary, width: 4),
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 20,
            offset: Offset(10, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "PRIMARY INPUT",
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 2.0,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
              shadows: [Shadow(color: AppColors.primary, blurRadius: 20)],
            ),
            decoration: const InputDecoration.collapsed(
              hintText: "1,000",
              hintStyle: TextStyle(color: Colors.white24),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _showCurrencySelector,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "${state.baseCurrency} - Base",
                    style: const TextStyle(
                      color: AppColors.textMain,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_drop_down, color: AppColors.textMain),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExchangeSection(state) {
    final double exchangeRate = state.liveRates[state.targetCurrency] ?? 0.0;
    final double inputValue = double.tryParse(_controller.text) ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle("PRIORITY EXCHANGE"),
        const SizedBox(height: 16),
        _buildCurrencyCard(
          flag: state.targetFlag,
          code: state.targetCurrency,
          name: state.targetName,
          rate: exchangeRate,
          symbol: state.targetSymbol,
          value: inputValue * exchangeRate,
        ),
        if (state.isOffline) ...[
          const SizedBox(height: 16),
          const Text(
            "> WARNING: OFFLINE MODE. RATES CACHED.",
            style: TextStyle(
              color: AppColors.danger,
              fontSize: 10,
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
        const SizedBox(height: 16),
        _buildSectionTitle("SECONDARY NODES"),
        const SizedBox(height: 16),
        state.secondaryCurrencies.isNotEmpty
            ? Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withOpacity(0.1),
                      AppColors.secondary.withOpacity(0.1),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.secondaryCurrencies.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final currency = state.secondaryCurrencies[index];
                    final double rate =
                        state.liveRates[currency['code']] ?? 0.0;
                    return _buildCurrencyRow(
                      flag: currency['flag']!,
                      code: currency['code']!,
                      name: currency['name']!,
                      rate: rate,
                      symbol: currency['symbol']!,
                      value: inputValue * rate,
                    );
                  },
                ),
              )
            : const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 24.0),
                  child: Text(
                    "> NO SECONDARY NODES DETECTED",
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontFamily: "monospace",
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.0,
                    ),
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCurrencyCard({
    required String flag,
    required String code,
    required String name,
    required double rate,
    required String symbol,
    required double value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(0.1),
            AppColors.secondary.withOpacity(0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withOpacity(0.1), blurRadius: 15),
        ],
      ),
      child: _buildCurrencyRow(
        flag: flag,
        code: code,
        name: name,
        rate: rate,
        symbol: symbol,
        value: value,
      ),
    );
  }

  Widget _buildCurrencyRow({
    required String flag,
    required String code,
    required String name,
    required double rate,
    required String symbol,
    required double value,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.background,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.secondary, width: 2),
          ),
          child: Center(
            child: Text(flag, style: const TextStyle(fontSize: 20)),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              code,
              style: const TextStyle(
                color: AppColors.textMain,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              name.toUpperCase(),
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 10,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const Spacer(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              "$symbol${value.toStringAsFixed(2)}",
              style: const TextStyle(
                fontFamily: 'monospace',
                color: AppColors.textMain,
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
            Text(
              "RATE: ${rate.toStringAsFixed(4)}",
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 10,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
