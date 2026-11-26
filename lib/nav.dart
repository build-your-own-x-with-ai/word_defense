import 'package:flutter/foundation.dart';

/// Asks the desk to reopen a book after the player chooses「选关」.
class DeskIntent extends ChangeNotifier {
  DeskIntent._();

  static final instance = DeskIntent._();

  String? editionId;
  String? bookId;

  void openBook(String editionId, String bookId) {
    this.editionId = editionId;
    this.bookId = bookId;
    notifyListeners();
  }
}
