import 'package:fixly/core/services/fixly_ai_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FixlyAiService.analyzeWithHeuristics', () {
    test('gas / fire words are treated as high-urgency safety cases', () {
      final r = FixlyAiService.analyzeWithHeuristics('في ريحة غاز في المطبخ');
      expect(r.urgency, 'High');
      expect(r.needsExpert, isTrue);
    });

    test('simple AC issue maps to Air Conditioning', () {
      final r = FixlyAiService.analyzeWithHeuristics('التكييف ضعيف');
      expect(r.serviceCategory, 'Air Conditioning');
    });

    test('AC compressor issue needs an expert', () {
      final r = FixlyAiService.analyzeWithHeuristics('التكييف كومبريسور بايظ');
      expect(r.serviceCategory, 'Air Conditioning');
      expect(r.needsExpert, isTrue);
    });

    test('confidence is within 0..1', () {
      final r = FixlyAiService.analyzeWithHeuristics('سباك لتسريب ماسورة');
      expect(r.confidence, inInclusiveRange(0.0, 1.0));
    });
  });
}
