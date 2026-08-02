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
    List<String> items = [];

    // 1. Get Title/Merchant (Shop Name)
    final genericHeaders = RegExp(
      r'welcome|tax\s*invoice|retail\s*bill|cash\s*memo|receipt|invoice|payment\s*receipt|sales\s*receipt|cash\s*receipt|bill|statement|official\s*receipt|account\s*summary|summary\s*of',
      caseSensitive: false,
    );
    if (lines.isNotEmpty) {
      for (int i = 0; i < lines.length && i < 6; i++) {
        final line = lines[i];
        final lowerLine = line.toLowerCase();
        // Skip lines containing dates, emails, websites, phone numbers or too short
        if (genericHeaders.hasMatch(line) || 
            lowerLine.contains('@') || 
            lowerLine.contains('.com') || 
            lowerLine.contains('.in') ||
            lowerLine.contains('date') || 
            lowerLine.contains('tel:') ||
            lowerLine.contains('phone') ||
            RegExp(r'\d{10}').hasMatch(line) ||
            line.length < 3) {
          continue;
        }
        title = line;
        break;
      }
    }

    // Clean up title
    title = title.replaceAll(RegExp(r'[^\w\s\-\&\.]'), '').trim();
    if (title.isEmpty) title = "Scanned Receipt";

    // 2. Extract Date (Word-based month support & numeric formats)
    final monthsMap = {
      'jan': 1, 'january': 1,
      'feb': 2, 'february': 2,
      'mar': 3, 'march': 3,
      'apr': 4, 'april': 4,
      'may': 5,
      'jun': 6, 'june': 6,
      'jul': 7, 'july': 7,
      'aug': 8, 'august': 8,
      'sep': 9, 'september': 9,
      'oct': 10, 'october': 10,
      'nov': 11, 'november': 11,
      'dec': 12, 'december': 12,
    };

    final wordDateRegex = RegExp(
      r'(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|jun(?:e)?|jul(?:y)?|aug(?:ust)?|sep(?:tember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\s+(\d{1,2})\s*,\s*(\d{4})',
      caseSensitive: false,
    );

    final numericDateRegex = RegExp(
      r'(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})|(\d{4})[/\-.](\d{1,2})[/\-.](\d{1,2})',
    );

    bool dateFound = false;

    // Check for word dates first (e.g. July 13, 2015)
    for (final line in lines) {
      final match = wordDateRegex.firstMatch(line);
      if (match != null) {
        try {
          final monthStr = match.group(1)!.toLowerCase();
          final day = int.parse(match.group(2)!);
          final year = int.parse(match.group(3)!);
          final month = monthsMap[monthStr] ?? 1;
          date = DateTime(year, month, day);
          dateFound = true;
          break;
        } catch (_) {}
      }
    }

    // Fallback to numeric formats (e.g. 07/04/15)
    if (!dateFound) {
      for (final line in lines) {
        final match = numericDateRegex.firstMatch(line);
        if (match != null) {
          try {
            if (match.group(1) != null) {
              final p1 = int.parse(match.group(1)!);
              final p2 = int.parse(match.group(2)!);
              int year = int.parse(match.group(3)!);
              if (year < 100) {
                year += 2000;
              }
              // Detect MM/DD/YYYY vs DD/MM/YYYY based on bounds
              if (p1 > 12 && p2 <= 12) {
                date = DateTime(year, p2, p1);
              } else if (p1 <= 12 && p2 > 12) {
                date = DateTime(year, p1, p2);
              } else {
                date = DateTime(year, p1, p2);
              }
            } else if (match.group(4) != null) {
              final year = int.parse(match.group(4)!);
              final month = int.parse(match.group(5)!);
              final day = int.parse(match.group(6)!);
              date = DateTime(year, month, day);
            }
            break;
          } catch (e) {}
        }
      }
    }

    // 3. Extract Amount
    final totalKeywords = [
      'grand total', 'net payable', 'payable', 'total due', 'total amount',
      'amount due', 'amount payable', 'total charges', 'total', 'net', 'amount', 
      'pay', 'due', 'sum', 'balance due', 'charges', 'received', 'rounded'
    ];
    double? foundTotal;
    
    // Match prices containing optional commas and 1 to 3 decimals
    final priceRegex = RegExp(r'(?:₹|Rs\.?|\$)?\s*(\d{1,3}(?:,\d{3})*(?:\.\d{1,3})?|\d+(?:\.\d{1,3})?)');

    // Search lines in reverse to find the grand total at the bottom first
    for (final line in lines.reversed) {
      final lowerLine = line.toLowerCase();
      if (totalKeywords.any((keyword) => lowerLine.contains(keyword))) {
        final matches = priceRegex.allMatches(line);
        double? maxInLine;
        for (final m in matches) {
          final cleanedPriceStr = m.group(1)?.replaceAll(',', '') ?? '';
          final val = double.tryParse(cleanedPriceStr);
          if (val != null && val < 1000000.0) {
            // Skip years
            if (val >= 2020 && val <= 2035 && !cleanedPriceStr.contains('.')) {
              continue;
            }
            if (maxInLine == null || val > maxInLine) {
              maxInLine = val;
            }
          }
        }
        if (maxInLine != null) {
          foundTotal = maxInLine;
          break;
        }
      }
    }

    // Fallback: Pick the maximum valid looking number in the receipt
    if (foundTotal == null) {
      final allPrices = <double>[];
      for (final line in lines) {
        final matches = priceRegex.allMatches(line);
        for (final m in matches) {
          final cleanedPriceStr = m.group(1)?.replaceAll(',', '') ?? '';
          final val = double.tryParse(cleanedPriceStr);
          if (val != null) {
            // Exclude year ranges
            if (val >= 2020 && val <= 2035 && !cleanedPriceStr.contains('.')) {
              continue;
            }
            // Exclude phone number/invoice ID ranges
            if (val > 1000000.0) {
              continue;
            }
            allPrices.add(val);
          }
        }
      }
      if (allPrices.isNotEmpty) {
        allPrices.sort();
        foundTotal = allPrices.last;
      }
    }

    amount = foundTotal ?? 0.0;

    // 4. Determine Category
    final lowerTitle = title.toLowerCase();
    final lowerFullText = text.toLowerCase();
    
    if (RegExp(r'restaurant|cafe|starbucks|mcdonald|food|hotel|dining|burger|pizza|coffee|tea|bakery|canteen|eats|grill|kitchen|swiggy|zomato|kfc|dominos|subway|bistro|deli|dhaba').hasMatch(lowerTitle) ||
        RegExp(r'restaurant|cafe|starbucks|mcdonald|food|hotel|dining|burger|pizza|coffee|tea|bakery|canteen|eats|grill|kitchen|swiggy|zomato|kfc|dominos|subway|bistro|deli|dhaba').hasMatch(lowerFullText)) {
      category = ExpenseCategory.food;
    } else if (RegExp(r'uber|ola|taxi|fuel|petrol|diesel|metro|railway|flight|travel|auto|cab|transport|shell|gas station|garage|rapido|indrive|loco|train|bus').hasMatch(lowerTitle) ||
               RegExp(r'uber|ola|taxi|fuel|petrol|diesel|metro|railway|flight|travel|auto|cab|transport|shell|gas station|garage|rapido|indrive|loco|train|bus').hasMatch(lowerFullText)) {
      category = ExpenseCategory.transport;
    } else if (RegExp(r'dmart|amazon|flipkart|zara|h\&m|grocery|mall|store|market|clothing|shoes|apparel|supermarket|mart|reliance|retail|billing|myntra|meesho|trends|max|pantaloons|lifestyle').hasMatch(lowerTitle) ||
               RegExp(r'dmart|amazon|flipkart|zara|h\&m|grocery|mall|store|market|clothing|shoes|apparel|supermarket|mart|reliance|retail|billing|myntra|meesho|trends|max|pantaloons|lifestyle').hasMatch(lowerFullText)) {
      category = ExpenseCategory.shopping;
    } else if (RegExp(r'netflix|spotify|cinema|movie|theater|club|concert|game|show|ticket|entertainment|pvr|bookmyshow').hasMatch(lowerTitle) ||
               RegExp(r'netflix|spotify|cinema|movie|theater|club|concert|game|show|ticket|entertainment|pvr|bookmyshow').hasMatch(lowerFullText)) {
      category = ExpenseCategory.entertainment;
    } else if (RegExp(r'power|electricity|water|gas|internet|wifi|phone|recharge|bill|postpaid|telecom|airtel|jio|bsnl|vi |recharge|broadband').hasMatch(lowerTitle) ||
               RegExp(r'power|electricity|water|gas|internet|wifi|phone|recharge|bill|postpaid|telecom|airtel|jio|bsnl|vi |recharge|broadband').hasMatch(lowerFullText)) {
      category = ExpenseCategory.utilities;
    } else if (RegExp(r'pharmacy|medical|doctor|hospital|clinic|medicine|dental|chemist|apollomed|health|apothecary|wellness|labs|patient|care\s*room|radiology|laboratory|services').hasMatch(lowerTitle) ||
               RegExp(r'pharmacy|medical|doctor|hospital|clinic|medicine|dental|chemist|apollomed|health|apothecary|wellness|labs|patient|care\s*room|radiology|laboratory|services').hasMatch(lowerFullText)) {
      category = ExpenseCategory.healthcare;
    } else if (RegExp(r'school|college|tuition|book|course|udemy|stationary|fee|education|library|academy|coaching|class|admission|semester|term').hasMatch(lowerTitle) ||
               RegExp(r'school|college|tuition|book|course|udemy|stationary|fee|education|library|academy|coaching|class|admission|semester|term').hasMatch(lowerFullText)) {
      category = ExpenseCategory.education;
    } else {
      category = ExpenseCategory.other;
    }

    // 5. Try to extract list items (supporting column-based layouts)
    final skipKeywords = RegExp(
      r'welcome|total|subtotal|tax|cash|balance|payment|invoice|bill|receipt|date|trade|name|shopping|type|upi|item|rs|\$|qty|quantity|price',
      caseSensitive: false,
    );

    final mixedPattern = RegExp(r'^([a-zA-Z\s\-]{3,25})\s+(?:₹|Rs\.?|\$)?\s*(\d+(?:\.\d{1,3})?)$', caseSensitive: false);
    final pureNamePattern = RegExp(r'^[a-zA-Z\s\-&]{3,25}$');
    final purePricePattern = RegExp(r'^(?:₹|Rs\.?|\$)?\s*(\d+(?:\.\d{1,3})?)$');

    // First: Look for row-based mixed lines
    for (final line in lines) {
      if (skipKeywords.hasMatch(line)) continue;
      final m = mixedPattern.firstMatch(line);
      if (m != null) {
        final name = m.group(1)!.trim();
        final price = m.group(2)!.trim();
        items.add("- $name: ₹$price");
      }
    }

    // Second: Fallback to column-based pairing if mixed lines didn't capture items
    if (items.isEmpty) {
      final List<String> names = [];
      final List<String> prices = [];

      for (final line in lines) {
        if (skipKeywords.hasMatch(line)) continue;
        
        if (pureNamePattern.hasMatch(line)) {
          names.add(line.trim());
        } else {
          final m = purePricePattern.firstMatch(line);
          if (m != null) {
            prices.add(m.group(1)!.trim());
          }
        }
      }

      final count = names.length < prices.length ? names.length : prices.length;
      for (int i = 0; i < count; i++) {
        items.add("- ${names[i]}: ₹${prices[i]}");
      }
    }

    // Third: Detect discount and coupon blocks to append
    final discountKeywords = RegExp(
      r'discount|coupon|promo|off|savings|deduction|less|discounted',
      caseSensitive: false,
    );
    for (final line in lines) {
      final lowerLine = line.toLowerCase();
      if (discountKeywords.hasMatch(lowerLine)) {
        final match = priceRegex.firstMatch(line);
        if (match != null) {
          final val = match.group(1)?.replaceAll(',', '') ?? '';
          if (double.tryParse(val) != null) {
            final nameMatch = line.split(RegExp(r'\d'))[0].replaceAll(RegExp(r'[^\w\s\-]'), '').trim();
            final cleanName = nameMatch.isEmpty ? "Discount/Coupon" : nameMatch;
            items.add("- $cleanName: -₹$val");
          }
        }
      }
    }

    // 6. Extract Bill/Receipt/Account Number
    String? billNumber;
    final billNoRegex = RegExp(
      r'(?:invoice|bill\s*no|bill\s*number|receipt\s*no|receipt\s*number|inv\s*no|txn\s*id|transaction\s*id|rec\s*no|account\s*#|account\s*no|account\s*number)[:#\s-]*([a-zA-Z0-9\-\/]{3,25})',
      caseSensitive: false,
    );
    for (final line in lines) {
      final match = billNoRegex.firstMatch(line);
      if (match != null) {
        billNumber = match.group(1)?.trim();
        break;
      }
    }

    String note = "Parsed from scanned bill.";
    if (billNumber != null && billNumber.isNotEmpty) {
      note = "Bill/Account No: $billNumber\n$note";
    }
    if (items.isNotEmpty) {
      note += "\n\nItems found:\n" + items.join('\n');
    }

    return ParsedReceipt(
      title: title,
      amount: amount,
      date: date,
      category: category,
      note: note,
    );
  }
}
