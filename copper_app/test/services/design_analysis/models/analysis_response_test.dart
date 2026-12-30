import 'package:copper_app/services/design_analysis/models/analysis_response.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AnalysisResponse', () {
    test('stores the prompt, response data, and the supplied received time', () {
      final DateTime received = DateTime.utc(2025, 1, 2, 3, 4, 5);

      final AnalysisResponse response = AnalysisResponse(
        prompt: 'Check power',
        responseData: '# Analysis',
        receivedTime: received,
      );

      expect(response.prompt, 'Check power');
      expect(response.responseData, '# Analysis');
      expect(response.timestamp, received);
    });

    test('defaults the timestamp to the current time', () {
      final DateTime before = DateTime.now();

      final AnalysisResponse response = AnalysisResponse(prompt: 'p', responseData: 'r');

      final DateTime after = DateTime.now();
      expect(response.timestamp.isBefore(before), isFalse);
      expect(response.timestamp.isAfter(after), isFalse);
    });
  });
}
