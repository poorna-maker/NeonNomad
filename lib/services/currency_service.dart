import 'dart:convert';

import 'package:http/http.dart' as http;

class CurrencyService {
  static Future<Map<String, double>> fetchRates(String baseCurrency) async {
    final url = Uri.parse("https://open.er-api.com/v6/latest/$baseCurrency");
    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        final rawRates = data["rates"];

        Map<String, double> parsedRates = {};
        rawRates.forEach((key, value) {
          parsedRates[key] = (value as num).toDouble();
        });

        return parsedRates;
      } else {
        throw Exception("Server Error ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Network Error $e");
    }
  }
}
