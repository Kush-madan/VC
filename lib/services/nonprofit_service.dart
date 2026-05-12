import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/nonprofit_org.dart';

class NonprofitService {
  static const _base = 'https://projects.propublica.org/nonprofits/api/v2';

  Future<List<NonprofitOrg>> search(String query, {int limit = 12}) async {
    final uri = Uri.parse('$_base/search.json').replace(
      queryParameters: {
        'q': query,
        'c_code[id]': '3', // 501(c)(3) public charities only
      },
    );

    final response = await http
        .get(uri, headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) return [];

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final list = (data['organizations'] as List? ?? []).cast<Map<String, dynamic>>();

    return list
        .take(limit)
        .map(NonprofitOrg.fromJson)
        .where((o) => o.ein > 0 && o.name.isNotEmpty)
        .toList();
  }
}
