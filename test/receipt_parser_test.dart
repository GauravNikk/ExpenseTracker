import 'package:flutter_test/flutter_test.dart';
import 'package:tracker/core/utils/receipt_parser.dart';
import 'package:tracker/data/models/expense.dart';

void main() {
  group('ReceiptParser Tests', () {
    test('Should parse standard receipt text successfully', () {
      const text = '''
Welcome to Restaurant
Base charge: ₹31.00
Distance charge: ₹25.00
Total: ₹56.00
Thank you!
''';
      final result = ReceiptParser.parse(text);
      expect(result.amount, 56.0);
      expect(result.category, ExpenseCategory.food);
    });

    test('Should correct OCR error when ₹ is misrecognized as 7 across all values', () {
      // User's exact case:
      // Base charge 731 (originally ₹31)
      // Distance charge for 6 km 725 (originally ₹25)
      // Subtotal 756 (originally ₹56)
      // Total 756 (originally ₹56)
      const text = '''
Delivery charge helps compensate your delivery partner fairly
Base charge: 731
Distance charge for 6 km: 725
Subtotal: 756
Total: 756
OKAY
''';
      final result = ReceiptParser.parse(text);
      // It should strip the leading '7' from 756 to get 56,
      // and verify that 31 (from 731) + 25 (from 725) = 56.
      expect(result.amount, 56.0);
    });

    test('Should correct OCR error when only the total has a leading 7 prepended due to ₹ misrecognition', () {
      const text = '''
Base charge: 31
Distance charge for 6 km: 25
Subtotal: 56
Total: 756
''';
      final result = ReceiptParser.parse(text);
      // It should strip the leading '7' from 756 because 31 + 25 = 56.
      expect(result.amount, 56.0);
    });

    test('Should correct OCR error when the corrected total matches a parsed subtotal candidate directly', () {
      const text = '''
Some Merchant Store
Total: 756
Subtotal: 56
''';
      final result = ReceiptParser.parse(text);
      // It should strip '7' from 756 because the corrected total 56 is found in the candidates list.
      expect(result.amount, 56.0);
    });

    test('Should not strip leading digit if no sum matches or corrected total is not in candidates', () {
      const text = '''
Total: 756
Some other number: 12
''';
      final result = ReceiptParser.parse(text);
      // 756 should not be stripped to 56 since there is no supporting evidence (like 56 or items summing to 56).
      expect(result.amount, 756.0);
    });

    test('Should not correct 1096 to 96 when it is parsed directly as 1096', () {
      const text = '''
Total: 1096
Other items: 1000 and 96
''';
      final result = ReceiptParser.parse(text);
      // 1096 should not be stripped because it does not start with '7'.
      expect(result.amount, 1096.0);
    });

    test('Should correctly parse total in columnar layout where labels and amounts are separated', () {
      const text = '''
Delivery charge helps compensate your delivery partner fairly
for fulfilling your order
Base charge
Distance charge for 6 km
Subtotal
Total
OKAY
31
25
756
56
''';
      final result = ReceiptParser.parse(text);
      // It should resolve using sum validation: 31 + 25 = 56, and correct the OCR '756' to '56'.
      expect(result.amount, 56.0);
    });

    test('Should correctly parse McDonald\'s bill using sum validation and recurring numbers check', () {
      const text = '''
Your order number is
196
MoDunalds Family Restaurant.
Hardcast le Restaurant PUT LID
Aupa)i?? Complex??Plot Nos.: 1A and 2/1
Rarga Reddy. lel. 738696291S 9866975192
Tax InvoIce
Crew 1d 920024665UANITHA JAMT
INV# O02400100003866
ORD #96 REC # 24/05/201I8 13:57:52
QTY ITEh
T Chicken Pack
1 MCEgg MCSaver
NO Ice
Sub-Total
CGST 2.5%
S6ST e 2.51
NUEGSIde 1
Eat-In Total
Card
Change
GSTIN 36AAAFHI33341ZU
GST Classitication-
T0TAL
284.76
68.58
353.34
8.83
8.83
371.00
371.00
0.00
Restaur ant ServIces SAC 996331
We value your teedback. Visit us on:
ww.MCduyvoice. in
''';
      final result = ReceiptParser.parse(text);
      // 371.00 should be detected successfully.
      expect(result.amount, 371.0);
    });
  });
}
