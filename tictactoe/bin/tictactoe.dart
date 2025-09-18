import 'dart:io';
import 'dart:math';

const int minSize = 3;
const int maxSize = 9;

int winLengthFor(int n) {
  if (n <= 4) return 3;
  if (n <= 6) return 4;
  return 5;
}

void main() {
  print('Крестики-нолики (консоль, Dart)');
  print('Координаты с 1. На больших полях нужна более длинная линия.');

  final rng = Random();

  while (true) {
    final mode = askMode();
    final n = askBoardSize();
    final winLen = winLengthFor(n);
    print('Для поля $n×$n нужно $winLen подряд.');

    var current = rng.nextBool() ? 'X' : 'O';
    print('Первый ходит: $current');

    final board = List.generate(n, (_) => List.generate(n, (_) => ' '));

    while (true) {
      printBoard(board);

      if (mode == 'pvp' || (mode == 'pve' && current == 'X')) {
        final move = askMove(board, current);
        board[move.$1][move.$2] = current;
      } else {
        final move = bestAIMove(board, current, opponent(current), rng, winLen);
        board[move.$1][move.$2] = current;
        print("Ход бота ($current): ${move.$1 + 1} ${move.$2 + 1}");
      }

      if (isWin(board, current, winLen)) {
        printBoard(board);
        print('$current wins!');
        break;
      }
      if (isDraw(board)) {
        printBoard(board);
        print('Ничья.');
        break;
      }
      current = opponent(current);
    }

    if (!askYesNo('Сыграем ещё раз? (y/n): ')) {
      print('Пока!');
      return;
    }
  }
}

String askMode() {
  while (true) {
    stdout.write(
      'Выбери режим: 1 — игрок против игрока, 2 — игрок против бота: ',
    );
    final s = stdin.readLineSync()?.trim();
    if (s == '1') return 'pvp';
    if (s == '2') return 'pve';
    print('Некорректный выбор. Введи 1 или 2.');
  }
}

int askBoardSize() {
  while (true) {
    stdout.write('Enter the size of the board ($minSize-$maxSize): ');
    final s = stdin.readLineSync();
    final n = int.tryParse(s ?? '');
    if (n != null && n >= minSize && n <= maxSize) return n;
    print('Invalid size, please enter again');
  }
}

(bool, int, int) _tryParseMove(String? line) {
  final parts = (line ?? '').trim().split(RegExp(r'\s+'));
  if (parts.length != 2) return (false, -1, -1);
  final r = int.tryParse(parts[0]);
  final c = int.tryParse(parts[1]);
  if (r == null || c == null) return (false, -1, -1);
  return (true, r - 1, c - 1);
}

(int, int) askMove(List<List<String>> board, String player) {
  final n = board.length;
  while (true) {
    stdout.write("$player's turn. Enter row and column (e.g. 1 2): ");
    final (ok, r, c) = _tryParseMove(stdin.readLineSync());
    if (!ok) {
      print('Нужно два числа через пробел.');
      continue;
    }
    if (r < 0 || r >= n || c < 0 || c >= n) {
      print('Координаты вне поля.');
      continue;
    }
    if (board[r][c] != ' ') {
      print('Клетка занята.');
      continue;
    }
    return (r, c);
  }
}

void printBoard(List<List<String>> b) {
  final n = b.length;
  stdout.writeln('  ${List.generate(n, (i) => '${i + 1}').join(' ')}');
  for (var i = 0; i < n; i++) {
    final row = b[i].map((v) => v == ' ' ? '.' : v).join(' ');
    stdout.writeln('${i + 1} $row');
  }
}

bool isDraw(List<List<String>> b) {
  for (final row in b) {
    for (final cell in row) {
      if (cell == ' ') return false;
    }
  }
  return true;
}

String opponent(String p) => p == 'X' ? 'O' : 'X';

bool isWin(List<List<String>> b, String p, int winLen) {
  final n = b.length;

  bool inBounds(int r, int c) => r >= 0 && r < n && c >= 0 && c < n;

  bool checkDir(int r, int c, int dr, int dc) {
    for (int k = 0; k < winLen; k++) {
      final rr = r + dr * k, cc = c + dc * k;
      if (!inBounds(rr, cc) || b[rr][cc] != p) return false;
    }
    return true;
  }

  for (int r = 0; r < n; r++) {
    for (int c = 0; c < n; c++) {
      if (b[r][c] != p) continue;
      if (checkDir(r, c, 1, 0)) return true;
      if (checkDir(r, c, 0, 1)) return true;
      if (checkDir(r, c, 1, 1)) return true;
      if (checkDir(r, c, 1, -1)) return true;
    }
  }
  return false;
}

(int, int) bestAIMove(
  List<List<String>> b,
  String me,
  String foe,
  Random rng,
  int winLen,
) {
  final n = b.length;

  final moves = <(int, int)>[];
  for (int r = 0; r < n; r++) {
    for (int c = 0; c < n; c++) {
      if (b[r][c] == ' ') moves.add((r, c));
    }
  }

  for (final m in moves) {
    b[m.$1][m.$2] = me;
    final win = isWin(b, me, winLen);
    b[m.$1][m.$2] = ' ';
    if (win) return m;
  }

  for (final m in moves) {
    b[m.$1][m.$2] = foe;
    final foeWin = isWin(b, foe, winLen);
    b[m.$1][m.$2] = ' ';
    if (foeWin) return m;
  }

  final center = (n ~/ 2, n ~/ 2);
  if (b[center.$1][center.$2] == ' ') return center;

  final corners = <(int, int)>[
    (0, 0),
    (0, n - 1),
    (n - 1, 0),
    (n - 1, n - 1),
  ].where((m) => b[m.$1][m.$2] == ' ').toList();
  if (corners.isNotEmpty) return corners[rng.nextInt(corners.length)];

  return moves[rng.nextInt(moves.length)];
}

bool askYesNo(String prompt) {
  while (true) {
    stdout.write(prompt);
    final s = (stdin.readLineSync() ?? '').trim().toLowerCase();
    if (s == 'y' || s == 'yes' || s == 'д' || s == 'да') return true;
    if (s == 'n' || s == 'no' || s == 'н' || s == 'нет') return false;
    print('Ответь y/yes/д/да или n/no/н/нет.');
  }
}
