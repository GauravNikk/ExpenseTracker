import 'package:tracker/data/models/expense.dart';

class ParsedReceipt {
  final String title;
  final double amount;
  final DateTime date;
  final ExpenseCategory category;
  final String note;

  ParsedReceipt({
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    required this.note,
  });
}

class ReceiptParser {
  static ParsedReceipt parse(String text) {
    final lines = text.split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty).toList();

    String title = "Receipt Expense";
    double amount = 0.0;
    DateTime date = DateTime.now();
    ExpenseCategory category = ExpenseCategory.other;

    // 1. Get Title/Merchant
    final genericHeaders = RegExp(
      r'welcome|tax\s*invoice|retail\s*bill|cash\s*memo|receipt|invoice|payment\s*receipt|sales\s*receipt|cash\s*receipt|bill|statement|official\s*receipt',
      caseSensitive: false,
    );
    if (lines.isNotEmpty) {
      for (int i = 0; i < lines.length && i < 6; i++) {
        final line = lines[i];
        final lowerLine = line.toLowerCase();
        if (genericHeaders.hasMatch(line) || 
            lowerLine.contains('@') || 
            lowerLine.contains('.com') || 
            lowerLine.contains('date') || 
            lowerLine.contains('tel:') ||
            RegExp(r'\d{10}').hasMatch(line) ||
            line.length < 3) {
          continue;
        }
        title = line;
        break;
      }
    }
    title = title.replaceAll(RegExp(r'[^\w\s\-\&\.]'), '').trim();
    if (title.isEmpty) title = "Scanned Receipt";

    // 2. Extract Date
    final numericDateRegex = RegExp(r'(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})|(\d{4})[/\-.](\d{1,2})[/\-.](\d{1,2})');
    for (final line in lines) {
      final match = numericDateRegex.firstMatch(line);
      if (match != null) {
        try {
          if (match.group(1) != null) {
            final p1 = int.parse(match.group(1)!);
            final p2 = int.parse(match.group(2)!);
            int year = int.parse(match.group(3)!);
            if (year < 100) year += 2000;
            date = (p1 > 12) ? DateTime(year, p2, p1) : DateTime(year, p1, p2);
          } else if (match.group(4) != null) {
            date = DateTime(int.parse(match.group(4)!), int.parse(match.group(5)!), int.parse(match.group(6)!));
          }
          break;
        } catch (_) {}
      }
    }

    // 3. Extract All Price Candidates
    final priceRegex = RegExp(r'(?:₹|Rs\.?|INR|Ruppe|Ruppes|\$)?\s*(\d+(?:[,\s]\d{3})*(?:\s*[\.\,]\s*\d{1,3})?)', caseSensitive: false);
    List<double> allNumbers = [];
    for (final l in lines) {
      String bridged = l;
      for (int j = 0; j < 2; j++) {
        bridged = bridged.replaceAllMapped(RegExp(r'(\d)\s+([0-9]{2,})'), (m) => '${m.group(1)}${m.group(2)}');
      }
      for (final m in priceRegex.allMatches(bridged)) {
        String cleaned = m.group(1)?.replaceAll(RegExp(r'[, \s]'), '').replaceAll(',', '.') ?? '';
        if ('.'.allMatches(cleaned).length > 1) {
          int lastDot = cleaned.lastIndexOf('.');
          cleaned = cleaned.substring(0, lastDot).replaceAll('.', '') + cleaned.substring(lastDot);
        }
        final v = double.tryParse(cleaned);
        if (v != null && v < 1000000.0) {
          if (v >= 2024 && v <= 2030 && !cleaned.contains('.')) continue;
          allNumbers.add(v);
        }
      }
    }

    // 4. Extract Amount
    double? foundTotal = _findSumValidatedTotal(allNumbers);

    if (foundTotal == null) {
      final totalKeywords = [
        'grand total', 'net payable', 'payable', 'total due', 'total amount',
        'amount due', 'amount payable', 'total', 'net', 'amount', 'pay', 'due', 'sum', 
        'balance', 'rupees', 'rupee', 'ruppe', 'ruppes', 'totel', 'subtotal'
      ];
      
      for (int i = lines.length - 1; i >= 0; i--) {
        final line = lines[i];
        if (totalKeywords.any((k) => line.toLowerCase().contains(k))) {
          List<String> contextLines = [];
          if (i > 0) contextLines.add(lines[i-1]);
          contextLines.add(line);
          if (i + 1 < lines.length) contextLines.add(lines[i+1]);

          String fullBlock = contextLines.join(' ');
          
          // BRIDGE: Join digits separated by spaces or artifacts (e.g., "7 56" -> "756")
          String bridged = fullBlock
              .replaceAll(RegExp(r'(?<=\d)\s*[I|l/]\s*(?=\d{2})'), '7') 
              .replaceAll(RegExp(r'(?<=\d)\s*[S]\s*(?=\d)'), '5')      
              .replaceAll(RegExp(r'(?<=\d)\s*[O]\s*(?=\d)'), '0');

          for (int j = 0; j < 3; j++) {
             bridged = bridged.replaceAllMapped(RegExp(r'(\d)\s+([0-9]{2,})'), (m) => '${m.group(1)}${m.group(2)}');
          }

          double? maxInContext;
          final matches = priceRegex.allMatches(bridged);
          for (final m in matches) {
            String cleaned = m.group(1)?.replaceAll(RegExp(r'[, \s]'), '').replaceAll(',', '.') ?? '';
            if ('.'.allMatches(cleaned).length > 1) {
              int lastDot = cleaned.lastIndexOf('.');
              cleaned = cleaned.substring(0, lastDot).replaceAll('.', '') + cleaned.substring(lastDot);
            }
            final val = double.tryParse(cleaned);
            if (val != null && val < 1000000.0) {
              if (val >= 2024 && val <= 2030 && !cleaned.contains('.')) continue;
              if (maxInContext == null || val > maxInContext) maxInContext = val;
            }
          }
          
          if (maxInContext != null) {
            foundTotal = maxInContext;
            break;
          }
        }
      }
    }

    if (foundTotal == null && allNumbers.isNotEmpty) {
      final sortedNumbers = List<double>.from(allNumbers)..sort();
      foundTotal = sortedNumbers.last;
    }

    amount = foundTotal ?? 0.0;
    
    // Apply OCR Error Correction (e.g. for misrecognized currency symbol ₹ -> 7)
    amount = _correctOcrErrors(amount, allNumbers);

    // 5. Determine Category
    final textLower = text.toLowerCase();
    if (RegExp(r'food|restaurant|cafe|burger|pizza|coffee|swiggy|zomato').hasMatch(textLower)) category = ExpenseCategory.food;
    else if (RegExp(r'uber|ola|taxi|fuel|petrol|travel|transport').hasMatch(textLower)) category = ExpenseCategory.transport;
    else if (RegExp(r'amazon|flipkart|mart|store|shopping|mall').hasMatch(textLower)) category = ExpenseCategory.shopping;
    else if (RegExp(r'bill|recharge|electricity|water|wifi|jio|airtel').hasMatch(textLower)) category = ExpenseCategory.utilities;
    else category = ExpenseCategory.other;

    return ParsedReceipt(
      title: title,
      amount: amount,
      date: date,
      category: category,
      note: "Parsed from scanned bill.",
    );
  }

  static double? _findSumValidatedTotal(List<double> allNumbers) {
    if (allNumbers.length < 3) return null;

    // Collect all numbers and their corrected candidates (starting with 7)
    List<double> candidates = [];
    for (double num in allNumbers) {
      candidates.add(num);
      String numStr = num.toStringAsFixed(2);
      if (numStr.endsWith('.00')) {
        numStr = numStr.substring(0, numStr.length - 3);
      }
      if (numStr.startsWith('7') && numStr.length >= 3) {
        double? corr = double.tryParse(numStr.substring(1));
        if (corr != null) {
          candidates.add(corr);
        }
      }
    }

    // Keep duplicates to allow identical taxes or line item values
    final nums = List<double>.from(candidates)..sort();

    // Check pairs (A + B = T) from largest to smallest candidate
    for (int t = nums.length - 1; t >= 0; t--) {
      final T = nums[t];
      for (int i = 0; i < t; i++) {
        for (int j = i + 1; j < t; j++) {
          if ((nums[i] + nums[j] - T).abs() < 0.01) {
            return T;
          }
        }
      }
    }

    // Check triples (A + B + C = T)
    for (int t = nums.length - 1; t >= 0; t--) {
      final T = nums[t];
      for (int i = 0; i < t; i++) {
        for (int j = i + 1; j < t; j++) {
          for (int k = j + 1; k < t; k++) {
            if ((nums[i] + nums[j] + nums[k] - T).abs() < 0.01) {
              return T;
            }
          }
        }
      }
    }

    // Heuristic: If a number >= 10.0 appears 2 or more times (e.g. Total, Grand Total, Card Payment),
    // and is the maximum of such recurring numbers, it is highly likely to be the total.
    double? maxRecurring;
    final counts = <double, int>{};
    for (final n in nums) {
      if (n < 10.0) continue; // ignore small values like quantities/dates
      counts[n] = (counts[n] ?? 0) + 1;
      if (counts[n]! >= 2) {
        if (maxRecurring == null || n > maxRecurring) {
          maxRecurring = n;
        }
      }
    }
    if (maxRecurring != null) {
      return maxRecurring;
    }
    
    return null;
  }

  static double _correctOcrErrors(double amount, List<double> allNumbers) {
    if (amount <= 0) return amount;

    String amountStr = amount.toStringAsFixed(2);
    if (amountStr.endsWith('.00')) {
      amountStr = amountStr.substring(0, amountStr.length - 3);
    }
    
    // Only strip if the amount starts with '7' (common '₹' -> '7' misrecognition)
    if (amountStr.startsWith('7') && amountStr.length >= 3) {
      String correctedStr = amountStr.substring(1);
      double? correctedAmount = double.tryParse(correctedStr);
      
      if (correctedAmount != null && correctedAmount > 0) {
        // Collect other candidate numbers, excluding the total amount itself to avoid circular checks
        List<double> otherNumbers = List<double>.from(allNumbers)..remove(amount);
        
        List<double> candidates = [];
        for (double num in otherNumbers) {
          candidates.add(num);
          String numStr = num.toStringAsFixed(2);
          if (numStr.endsWith('.00')) {
            numStr = numStr.substring(0, numStr.length - 3);
          }
          // If another candidate starts with '7', add its corrected version too
          if (numStr.startsWith('7') && numStr.length >= 3) {
            double? corr = double.tryParse(numStr.substring(1));
            if (corr != null) {
              candidates.add(corr);
            }
          }
        }
        
        candidates = candidates.toSet().toList();
        
        // 1. Check if any two candidates sum to the corrected amount
        for (int i = 0; i < candidates.length; i++) {
          for (int j = i + 1; j < candidates.length; j++) {
            if ((candidates[i] + candidates[j] - correctedAmount).abs() < 0.01) {
              return correctedAmount;
            }
          }
        }
        
        // 2. Check if the corrected amount itself is present in the candidates
        if (candidates.contains(correctedAmount)) {
          return correctedAmount;
        }
      }
    }
    
    return amount;
  }
}
