import 'package:ice/src/checklist/checklist.dart';

/// Упорядоченный набор checklists (§4).
final class ChecklistSet {
  const ChecklistSet({required this.checklists});

  final List<Checklist> checklists;

  /// Суммарное число пар во всех checklists (§4).
  int get totalPairs {
    var count = 0;
    for (final checklist in checklists) {
      count += checklist.pairs.length;
    }
    return count;
  }

  /// Копия с переопределёнными полями.
  ChecklistSet copyWith({List<Checklist>? checklists}) =>
      ChecklistSet(checklists: checklists ?? this.checklists);
}
