import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.init();
  runApp(const UgiinHaanApp());
}

// ═════════════ Өнгөний палитр (Монгол цаасан сэдэв) ═════════════
class Pal {
  static const paper = Color(0xFFF6EBD3); // цаасны өнгө
  static const paper2 = Color(0xFFEAD9B5);
  static const cell = Color(0xFFFFFBF0);
  static const blue = Color(0xFF0F3D8C); // хөх
  static const gold = Color(0xFFC9962B); // алт
  static const goldSoft = Color(0xFFF3DC9A);
  static const red = Color(0xFFB3261E); // улаан
  static const ink = Color(0xFF3B2A1A);
  static const green = Color(0xFF2E7D4F);
}

const letterCost = 50;
const wordCost = 150;
const winReward = 50;

String mmss(int s) =>
    '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

// ═════════════ Хадгалалт (SharedPreferences) ═════════════
class Store {
  static late SharedPreferences _p;

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
  }

  static String get name => _p.getString('name') ?? '';
  static set name(String v) {
    _p.setString('name', v);
  }

  static int get coins => _p.getInt('coins') ?? 300;
  static set coins(int v) {
    _p.setInt('coins', v);
  }

  static bool isDone(int i) => _p.getBool('done_$i') ?? false;
  static bool isUnlocked(int i) => i == 0 || isDone(i - 1);
  static int? best(int i) => _p.getInt('best_$i');
  static int stars(int i) => _p.getInt('stars_$i') ?? 0;

  static void saveResult(int i, int seconds, int stars) {
    _p.setBool('done_$i', true);
    final b = best(i);
    if (b == null || seconds < b) _p.setInt('best_$i', seconds);
    if (stars > Store.stars(i)) _p.setInt('stars_$i', stars);
  }

  static Future<void> clear() => _p.clear();
}

// ═════════════ Өгөгдлийн загвар ═════════════
enum Dir { across, down }

class Clue {
  final int row, col;
  final Dir dir;
  final String answer, text;
  int no = 0;

  Clue(this.row, this.col, this.dir, this.answer, this.text);

  List<Point<int>> get cells => [
    for (var i = 0; i < answer.length; i++)
      dir == Dir.across ? Point<int>(col + i, row) : Point<int>(col, row + i),
  ];
}

class Puzzle {
  final String name;
  final List<Clue> clues;
  final Map<Point<int>, String> solution = {};
  final Map<Point<int>, int> numbers = {};
  late final int rows, cols;

  Puzzle(this.name, this.clues) {
    for (final c in clues) {
      final cs = c.cells;
      for (var i = 0; i < cs.length; i++) {
        solution[cs[i]] = c.answer[i];
      }
    }
    final starts = {for (final c in clues) Point<int>(c.col, c.row)}.toList()
      ..sort((a, b) => a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x));
    for (var i = 0; i < starts.length; i++) {
      numbers[starts[i]] = i + 1;
    }
    for (final c in clues) {
      c.no = numbers[Point<int>(c.col, c.row)]!;
    }
    rows = solution.keys.map((p) => p.y).reduce(max) + 1;
    cols = solution.keys.map((p) => p.x).reduce(max) + 1;
  }

  List<Clue> cluesAt(Point<int> p) =>
      clues.where((c) => c.cells.contains(p)).toList();
}

final puzzles = <Puzzle>[
  Puzzle('Түвшин 1', [
    Clue(
      0,
      0,
      Dir.down,
      'ЗУУХ',
      'Хоол иддэггүй ч өдөр бүр хоол хийдэг зүйл юу вэ?',
    ),
    Clue(3, 0, Dir.across, 'ХОНЬ', 'Ямаатай хамт тэжээдэг ноост мал'),
    Clue(
      3,
      2,
      Dir.down,
      'НАРС',
      'Дөрвөн улиралд өнгөө өөрчилдөггүй шилмүүст ургамал юу вэ?',
    ),
    Clue(
      5,
      0,
      Dir.across,
      'ШИРЭЭ',
      'Дөрвөн хөлтэй ч нэг ч алхам хийдэггүй зүйл юу вэ?',
    ),
  ]),
  Puzzle('Түвшин 2', [
    Clue(
      0,
      2,
      Dir.down,
      'ДУГУЙ',
      'Хоёр дугуйтай, дөрөө жийж хөдөлдөг унаа юу вэ?',
    ),
    Clue(4, 0, Dir.across, 'НОЙОН', 'Эртний язгууртан, захирагч'),
    Clue(
      4,
      0,
      Dir.down,
      'НАР',
      'Өглөө бүр мандаж, орой бүр уулын цаагуур нуугддаг юу вэ?',
    ),
    Clue(
      4,
      4,
      Dir.down,
      'НЭР',
      'Хүн бүрийн нэрийг хадгалж, өөрийг нь бусдаас ялгадаг зүйл юу вэ?',
    ),
    Clue(
      6,
      2,
      Dir.across,
      'САР',
      'Тэнгэрт шөнө гэрэлтэх боловч өөрөө гэрэл гаргадаггүй зүйл юу вэ?',
    ),
  ]),
  Puzzle('Түвшин 3', [
    Clue(
      0,
      4,
      Dir.down,
      'ЗҮРХ',
      'Хүний биеийн цусыг бүх хэсэгт хүргэдэг эрхтэн юу вэ?',
    ),
    Clue(
      1,
      0,
      Dir.down,
      'ЗААН',
      'Дэлхийн хамгийн том хуурай газрын амьтан юу вэ?',
    ),
    Clue(1, 2, Dir.down, 'ВАЗА', 'Цэцэг байрлуулдаг сав'),
    Clue(
      1,
      4,
      Dir.across,
      'ҮС',
      'Хүний толгой дээр ургаж, тайруулах тусам дахин ургадаг зүйл юу вэ?',
    ),
    Clue(
      2,
      0,
      Dir.across,
      'АГААР',
      'Харагддаггүй ч салхинд мэдрэгддэг зүйл юу вэ?',
    ),
  ]),
  Puzzle('Түвшин 4', [
    Clue(
      0,
      0,
      Dir.across,
      'ЦАГ',
      'Өөрөө хөдөлдөггүй ч цаг хугацааг хэлж өгдөг зүйл юу вэ?',
    ),
    Clue(
      0,
      2,
      Dir.down,
      'ГОЛ',
      'Хөлгүй ч зам даган урсаж, далайд цутгадаг юу вэ?',
    ),
    Clue(1, 2, Dir.across, 'ОЮУН', 'Ухаан, мэдлэг'),
    Clue(
      1,
      4,
      Dir.down,
      'УТАС',
      'Амьгүй атлаа мэдээлэл дамжуулж чаддаг зүйл юу вэ?',
    ),
    Clue(
      3,
      3,
      Dir.across,
      'ЛАА',
      'Өөрөө жижиг ч харанхуйг үргээж чаддаг зүйл юу вэ?',
    ),
  ]),
  Puzzle('Түвшин 5', [
    Clue(
      0,
      2,
      Dir.down,
      'БАРИМТ',
      'Худал хэлж чаддаггүй ч олон зүйлийг илчилдэг зүйл юу вэ?',
    ),
    Clue(
      1,
      1,
      Dir.across,
      'БАЙШИН',
      'Хүн амьдрахад зориулж барьсан дулаан орон байр юу вэ?',
    ),
    Clue(
      1,
      4,
      Dir.down,
      'ШҮХЭР',
      'Бороо ороход дэлгэрч, нартай үед эвхэгддэг зүйл юу вэ?',
    ),
    Clue(
      1,
      6,
      Dir.down,
      'НАС',
      'Өдөр бүр нэмэгддэг ч хэзээ ч хасагддаггүй хүний тоо юу вэ?',
    ),
    Clue(
      4,
      0,
      Dir.across,
      'НОМ',
      'Ам нээхгүйгээр олон түүх ярьж өгдөг зүйл юу вэ?',
    ),
    Clue(
      5,
      2,
      Dir.across,
      'ТӨРӨЛТ',
      'Хүн бүрийн эхлэл боловч хэн ч сонгож чаддаггүй зүйл юу вэ?',
    ),
  ]),
  Puzzle('Түвшин 6', [
    Clue(
      0,
      5,
      Dir.down,
      'ШҮД',
      'Хүн бүрийн нүүрэнд байдаг, инээхэд ил гардаг зүйл юу вэ?',
    ),
    Clue(
      2,
      3,
      Dir.across,
      'МОД',
      'Үндэс нь газарт, орой нь тэнгэрт тэмүүлдэг юу вэ?',
    ),
    Clue(2, 3, Dir.down, 'МЭДЛЭГ', 'Хуваалцах тусам улам ихэсдэг зүйл юу вэ?'),
    Clue(
      4,
      0,
      Dir.across,
      'ЗҮҮД',
      'Хүн унтаж байхдаа үздэг гайхамшигт дүрслэл юу вэ?',
    ),
    Clue(4, 0, Dir.down, 'ЗАМ', 'Машин явдаг зам'),
    Clue(
      6,
      2,
      Dir.across,
      'ДЭЭЛ',
      'Хүнийг халуун хүйтнээс хамгаалдаг монгол үндэсний хувцас юу вэ?',
    ),
  ]),
  Puzzle('Түвшин 7', [
    Clue(
      0,
      2,
      Dir.down,
      'ДАВС',
      'Хоолны амтыг нэмэгдүүлдэг цагаан талст юу вэ?',
    ),
    Clue(
      1,
      1,
      Dir.across,
      'ЦАЙ',
      'Амттай хоолны дараа уудаг халуун шингэн юу вэ?',
    ),
    Clue(1, 5, Dir.down, 'МЭДЭЭ', 'Шинэ сонин, мэдээлэл'),
    Clue(
      1,
      7,
      Dir.down,
      'ДӨРӨӨ',
      'Морь унасан хүний хөлд угладаг хэрэгсэл юу вэ?',
    ),
    Clue(
      3,
      2,
      Dir.across,
      'СҮҮДЭР',
      'Гэрэлд дагаж, харанхуйд алга болдог зүйл юу вэ?',
    ),
    Clue(5, 0, Dir.across, 'ЭРДЭНЭ', 'Үнэт чулуу'),
  ]),
  Puzzle('Түвшин 8', [
    Clue(
      0,
      1,
      Dir.across,
      'ХӨГЖИМ',
      'Хүмүүсийн мэдрэмжийг аялгуугаар илэрхийлдэг урлаг юу вэ?',
    ),
    Clue(
      0,
      4,
      Dir.down,
      'ЖОЛОО',
      'Эмээл дээр морийг удирдахад хэрэглэдэг хэрэгсэл юу вэ?',
    ),
    Clue(
      0,
      6,
      Dir.down,
      'МАНАН',
      'Өглөөний шүүдэр шиг жижигхэн дуслууд үүсгэдэг байгалийн үзэгдэл юу вэ?',
    ),
    Clue(
      1,
      0,
      Dir.down,
      'ЦАС',
      'Өвөл цагаан хөнжил нөмрүүлж, хавар хайлдаг зүйл юу вэ?',
    ),
    Clue(2, 0, Dir.across, 'АЯЛАЛ', 'Шинэ газраар явах явдал'),
    Clue(
      2,
      2,
      Dir.down,
      'ЛУУВАН',
      'Газар доор ургаж, туулай их дуртай иддэг ногоо юу вэ?',
    ),
    Clue(6, 1, Dir.across, 'ШАР', 'Алтны өнгө'),
  ]),
  Puzzle('Түвшин 9', [
    Clue(
      0,
      2,
      Dir.down,
      'УЛБООВ',
      'Монголчуудын уламжлалт баярын хамгийн хүндтэй идээ юу вэ?',
    ),
    Clue(
      0,
      4,
      Dir.across,
      'ТОЛЬ',
      'Дуугүй атлаа хүний дүр төрхийг яг адилхан харуулдаг зүйл юу вэ?',
    ),
    Clue(
      0,
      4,
      Dir.down,
      'ТҮЛХҮҮР',
      'Хаалга онгойлгоход хэрэг болдог жижиг төмөр зүйл юу вэ?',
    ),
    Clue(
      1,
      0,
      Dir.across,
      'ШИЛ',
      'Өөрөө өнгөгүй ч орчин тойрныг харагдуулдаг зүйл юу вэ?',
    ),
    Clue(1, 0, Dir.down, 'ШӨНӨ', 'Харанхуй цаг'),
    Clue(
      2,
      2,
      Dir.across,
      'БУЛЧИН',
      'Хүний биеийг хөдөлгөж, хүч чадал өгдөг эрхтэн юу вэ?',
    ),
    Clue(
      2,
      7,
      Dir.down,
      'НҮХ',
      'Хэдий чинээ их авна, төдий чинээ томордог зүйл юу вэ?',
    ),
  ]),
  Puzzle('Түвшин 10', [
    Clue(
      0,
      0,
      Dir.across,
      'ТЭМЭЭ',
      'Говийн хөлөг хэмээн нэрлэгддэг бөхтэй амьтан юу вэ?',
    ),
    Clue(
      0,
      2,
      Dir.down,
      'МАЛГАЙ',
      'Хүний толгойг халхалж, нар салхинаас хамгаалдаг зүйл юу вэ?',
    ),
    Clue(
      0,
      6,
      Dir.down,
      'МӨР',
      'Хаана ч явсан хүний хөлийг дагаж явдаг зүйл юу вэ?',
    ),
    Clue(
      2,
      0,
      Dir.across,
      'БОЛЖМОР',
      'Өглөө бүр хүмүүсийн сэрэх дохио болдог шувуу юу вэ?',
    ),
    Clue(
      4,
      2,
      Dir.across,
      'АЙРАГ',
      'Монголчуудын уламжлалт цагаан идээний нэг, исгэсэн ундаа юу вэ?',
    ),
    Clue(
      4,
      6,
      Dir.down,
      'ГҮҮР',
      'Хоёр хүнийг холбож, хол газрыг ойртуулдаг зүйл юу вэ?',
    ),
    Clue(7, 1, Dir.across, 'ШОНХОР', 'Агнадаг махчин шувуу'),
  ]),
  Puzzle('Түвшин 11', [
    Clue(
      0,
      0,
      Dir.across,
      'БОРОО',
      'Тэнгэрээс бууж, газрын хөрсийг чийгшүүлдэг зүйл юу вэ?',
    ),
    Clue(
      0,
      0,
      Dir.down,
      'БОДОЛ',
      'Хүн бүрт байдаг ч хэн ч барьж чаддаггүй зүйл юу вэ?',
    ),
    Clue(
      0,
      3,
      Dir.down,
      'ОНГОЦ',
      'Өөрөө нисдэггүй ч хүнийг тэнгэрт хүргэдэг зүйл юу вэ?',
    ),
    Clue(
      0,
      7,
      Dir.down,
      'ЭРВЭЭХЭЙ',
      'Далавчтай ч онгоц биш, цэцэг дамжин нисдэг юу вэ?',
    ),
    Clue(2, 3, Dir.across, 'ГУРАВ', 'Хоёроос хойших тоо'),
    Clue(4, 5, Dir.down, 'НЭГ', 'Хамгийн анхны тоо'),
    Clue(5, 5, Dir.across, 'ЭНХ', 'Дайн байхгүй амар амгалан байдал'),
    Clue(6, 1, Dir.across, 'ЗУРАГ', 'Харандаагаар зурсан дүрс'),
  ]),
  Puzzle('Түвшин 12', [
    Clue(
      0,
      3,
      Dir.across,
      'ГУТАЛ',
      'Хүний хөлд углаж, алхахад тусалдаг зүйл юу вэ?',
    ),
    Clue(0, 5, Dir.down, 'ТАЛ', 'Өргөн хээрийн нутаг'),
    Clue(
      2,
      1,
      Dir.across,
      'АМЛАЛТ',
      'Хэлэхэд амархан ч биелүүлэхэд хэцүү зүйл юу вэ?',
    ),
    Clue(
      2,
      2,
      Dir.down,
      'МАЛЧИН',
      'Мал сүргийг бэлчээрт хариулж явдаг хүнийг юу гэдэг вэ?',
    ),
    Clue(
      4,
      0,
      Dir.across,
      'ҮҮЛ',
      'Хөлгүй атлаа тэнгэрээр нүүдэллэдэг зүйл юу вэ?',
    ),
    Clue(
      4,
      5,
      Dir.down,
      'ХАЙР',
      'Нүдэнд харагдахгүй ч зүрхэнд мэдрэгддэг зүйл юу вэ?',
    ),
    Clue(5, 4, Dir.across, 'БАЙР', 'Баяр, жаргалтай байдал'),
    Clue(7, 0, Dir.across, 'ТЭНГЭР', 'Дээр харагдах хөх орон зай'),
  ]),
  Puzzle('Түвшин 13', [
    Clue(0, 5, Dir.across, 'ХӨХ', 'Тэнгэрийн өнгө'),
    Clue(0, 7, Dir.down, 'ХОНХ', 'Дуугардаг төмөр зүйл'),
    Clue(1, 3, Dir.down, 'БАЯР', 'Тэмдэглэдэг гоё өдөр'),
    Clue(2, 2, Dir.across, 'ХАЛУУН', 'Хүйтний эсрэг'),
    Clue(3, 0, Dir.down, 'НАРАН', 'Өдөр тэнгэрт гийдэг гэрэлт од'),
    Clue(
      4,
      0,
      Dir.across,
      'АВАРГА',
      'Монгол бөхийн барилдаанд түрүүлсэн бөхөд олгодог цол юу вэ?',
    ),
    Clue(
      6,
      0,
      Dir.across,
      'АЛЧУУР',
      'Хэдий чинээ арчина, төдий чинээ норгодог зүйл юу вэ?',
    ),
    Clue(
      6,
      4,
      Dir.down,
      'УС',
      'Дусал дуслаар нийлж, гол мөрөн болдог зүйл юу вэ?',
    ),
  ]),
  Puzzle('Түвшин 14', [
    Clue(
      0,
      2,
      Dir.across,
      'ААРУУЛ',
      'Таван хошуу малын сүүгээр хийдэг цагаан идээ юу вэ?',
    ),
    Clue(
      0,
      3,
      Dir.down,
      'АМЬДРАЛ',
      'Хүн бүрийн туулдаг ч хэн ч адилхан туулдаггүй зүйл юу вэ?',
    ),
    Clue(0, 6, Dir.down, 'УУЛ', 'Өндөр, чулуутай газар'),
    Clue(2, 0, Dir.across, 'МОРЬ', 'Адуу, унадаг амьтан'),
    Clue(3, 3, Dir.across, 'ДҮҮ', 'Ахынхаа эсрэг, бага нь'),
    Clue(4, 6, Dir.down, 'ХАР', 'Нүүрсний өнгө'),
    Clue(
      5,
      0,
      Dir.across,
      'ХАРАНДАА',
      'Хоёр үзүүртэй, бичихэд ашигладаг хэрэгсэл юу вэ?',
    ),
    Clue(5, 0, Dir.down, 'ХЭЛ', 'Хүн ярихад хэрэглэдэг'),
  ]),
  Puzzle('Түвшин 15', [
    Clue(0, 2, Dir.down, 'ГЭР', 'Нүүдэлчдийн сууц'),
    Clue(0, 5, Dir.across, 'ӨВС', 'Малын идэх ногоон ургамал'),
    Clue(
      0,
      7,
      Dir.down,
      'СОЛОНГО',
      'Өнгө өнгөөр солонгорч, борооны дараа тэнгэрт үзэгддэг зүйл юу вэ?',
    ),
    Clue(
      2,
      0,
      Dir.across,
      'МӨРӨӨДӨЛ',
      'Харагддаггүй ч хүнийг урагшлуулдаг хүч юу вэ?',
    ),
    Clue(
      2,
      0,
      Dir.down,
      'МӨС',
      'Өвөл гол мөрнийг хатуу шил мэт болгодог зүйл юу вэ?',
    ),
    Clue(4, 0, Dir.across, 'САВ', 'Юм хийж хадгалдаг эдлэл'),
    Clue(4, 4, Dir.down, 'ЭЭЖ', 'Таныг төрүүлсэн эмэгтэй'),
    Clue(5, 3, Dir.across, 'ЦЭЦЭГ', 'Ургамлын гоёмсог хэсэг'),
  ]),
];

/// Өдөр бүр, нээгдсэн түвшнүүдээс нэгийг санал болгоно.
int unlockedCount() {
  var n = 1;
  while (n < puzzles.length && Store.isDone(n - 1)) {
    n++;
  }
  return n;
}

int dailyIndex() {
  final d = DateTime.now();
  return (d.year * 372 + d.month * 31 + d.day) % unlockedCount();
}

// ═════════════ Тоглоомын логик (ChangeNotifier) ═════════════
class GameController extends ChangeNotifier {
  GameController(this.index) : puzzle = puzzles[index] {
    current = puzzle.clues.first;
    cursor = current.cells.first;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!finished) {
        seconds++;
        notifyListeners();
      }
    });
  }

  final int index;
  final Puzzle puzzle;
  final Map<Point<int>, String> typed = {};
  final Set<Point<int>> mistakes = {};
  late Clue current;
  late Point<int> cursor;
  int seconds = 0;
  int stars = 0;
  bool finished = false;
  bool firstClear = false;
  Timer? _timer;

  void Function(String)? onMessage;
  VoidCallback? onWin;

  void _say(String m) => onMessage?.call(m);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool clueSolved(Clue c) {
    final cs = c.cells;
    for (var i = 0; i < cs.length; i++) {
      if (typed[cs[i]] != c.answer[i]) return false;
    }
    return true;
  }

  void tapCell(Point<int> p) {
    final here = puzzle.cluesAt(p);
    if (here.isEmpty) return;
    if (cursor == p && here.length > 1) {
      current = here.firstWhere((c) => c != current, orElse: () => current);
    } else if (!here.contains(current)) {
      current = here.first;
    }
    cursor = p;
    notifyListeners();
  }

  void jumpTo(Clue c) {
    current = c;
    final cs = c.cells;
    cursor = cs.firstWhere((p) => typed[p] == null, orElse: () => cs.first);
    notifyListeners();
  }

  void step(int d) {
    final n = puzzle.clues.length;
    final i = puzzle.clues.indexOf(current);
    jumpTo(puzzle.clues[(i + d + n) % n]);
  }

  /// Зөв бөглөгдсөн үгийн нүд түгжигдэнэ (бичиж дарж болохгүй).
  bool isLocked(Point<int> p) => puzzle.cluesAt(p).any(clueSolved);

  void type(String ch) {
    if (finished) return;
    final cs = current.cells;
    var i = cs.indexOf(cursor);
    if (i < 0) i = 0;
    // Түгжигдсэн нүдийг алгасаж, дараагийн чөлөөтэй нүдэнд бичнэ.
    while (i < cs.length && isLocked(cs[i])) {
      i++;
    }
    if (i >= cs.length) return;
    HapticFeedback.selectionClick();
    cursor = cs[i];
    typed[cursor] = ch;
    mistakes.remove(cursor);
    if (i < cs.length - 1) cursor = cs[i + 1];
    notifyListeners();
    _afterEdit();
  }

  void erase() {
    if (finished) return;
    if (typed.containsKey(cursor)) {
      if (isLocked(cursor)) return;
      typed.remove(cursor);
    } else {
      // Өмнөх нүд рүү ухарч устгана (түгжигдсэн нүдийг алгасна).
      final cs = current.cells;
      var i = cs.indexOf(cursor) - 1;
      while (i >= 0 && isLocked(cs[i])) {
        i--;
      }
      if (i >= 0) {
        cursor = cs[i];
        typed.remove(cursor);
      }
    }
    mistakes.remove(cursor);
    notifyListeners();
  }

  bool _pay(int cost) {
    if (Store.coins < cost) {
      _say('Мөнгө дутуу байна ($cost₮ хэрэгтэй)');
      return false;
    }
    Store.coins -= cost;
    return true;
  }

  void revealLetter() {
    if (finished) return;
    if (typed[cursor] == puzzle.solution[cursor]) {
      _say('Энэ нүд аль хэдийн зөв байна');
      return;
    }
    if (!_pay(letterCost)) {
      notifyListeners();
      return;
    }
    typed[cursor] = puzzle.solution[cursor]!;
    mistakes.remove(cursor);
    notifyListeners();
    _afterEdit();
  }

  void revealWord() {
    if (finished) return;
    if (clueSolved(current)) {
      _say('Энэ үгийг аль хэдийн бөглөсөн байна');
      return;
    }
    if (!_pay(wordCost)) {
      notifyListeners();
      return;
    }
    final cs = current.cells;
    for (var i = 0; i < cs.length; i++) {
      typed[cs[i]] = current.answer[i];
      mistakes.remove(cs[i]);
    }
    notifyListeners();
    _afterEdit();
  }

  void _afterEdit() {
    if (typed.length != puzzle.solution.length) return;
    final bad = <Point<int>>{};
    puzzle.solution.forEach((p, l) {
      if (typed[p] != l) bad.add(p);
    });
    if (bad.isEmpty) {
      _finish();
    } else {
      mistakes
        ..clear()
        ..addAll(bad);
      notifyListeners();
      _say('Буруу үсгүүд улаанаар тодорлоо');
    }
  }

  void _finish() {
    finished = true;
    _timer?.cancel();
    stars = seconds <= 90 ? 3 : (seconds <= 180 ? 2 : 1);
    firstClear = !Store.isDone(index);
    Store.saveResult(index, seconds, stars);
    if (firstClear) Store.coins += winReward;
    HapticFeedback.heavyImpact();
    notifyListeners();
    onWin?.call();
  }
}

// ═════════════ Апп ═════════════
class UgiinHaanApp extends StatelessWidget {
  const UgiinHaanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Үгийн Хаан',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Pal.paper,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Pal.blue,
          brightness: Brightness.light,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Pal.paper2,
          indicatorColor: Pal.goldSoft,
        ),
      ),
      home: const RootShell(),
    );
  }
}

// ═════════════ Цаасан дэвсгэр + хээ (CustomPaint) ═════════════
class PaperBackground extends StatelessWidget {
  final Widget child;
  const PaperBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Pal.paper, Pal.paper2],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: OrnamentPainter())),
          child,
        ],
      ),
    );
  }
}

/// Дээд талын "угалз" хээний зурвас ба нарны дүрс.
class OrnamentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sun = Paint()..color = Pal.gold.withAlpha(35);
    canvas.drawCircle(Offset(size.width - 30, 60), 70, sun);

    final line = Paint()
      ..color = Pal.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    canvas.drawLine(const Offset(0, 4), Offset(size.width, 4), line);
    canvas.drawLine(const Offset(0, 24), Offset(size.width, 24), line);
    for (double x = 4; x < size.width; x += 18) {
      final p = Path()
        ..moveTo(x, 20)
        ..lineTo(x + 12, 20)
        ..lineTo(x + 12, 8)
        ..lineTo(x + 3, 8)
        ..lineTo(x + 3, 15)
        ..lineTo(x + 8, 15);
      canvas.drawPath(p, line);
    }
  }

  @override
  bool shouldRepaint(OrnamentPainter old) => false;
}

Widget starRow(int n, {double size = 20}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < 3; i++)
      Icon(
        i < n ? Icons.star_rounded : Icons.star_outline_rounded,
        size: size,
        color: i < n ? Pal.gold : Pal.blue.withAlpha(70),
      ),
  ],
);

// ═════════════ Үндсэн бүрхүүл: доод цэс ═════════════
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int tab = 0;

  void refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final pages = [
      PlayTab(onChanged: refresh),
      const StatsTab(),
      SettingsTab(onChanged: refresh),
    ];
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 20),
            child: pages[tab],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Тоглох',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'Амжилт',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_rounded),
            label: 'Тохиргоо',
          ),
        ],
      ),
    );
  }
}

// ═════════════ Таб 1: Тоглох ═════════════
class PlayTab extends StatelessWidget {
  final VoidCallback onChanged;
  const PlayTab({super.key, required this.onChanged});

  Future<void> _open(BuildContext ctx, int i) async {
    await Navigator.push(
      ctx,
      MaterialPageRoute(builder: (_) => GameScreen(index: i)),
    );
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final name = Store.name;
    final d = dailyIndex();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        Text(
          name.isEmpty ? 'Сайн уу!' : 'Сайн уу, $name!',
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: Pal.blue,
          ),
        ),
        const Text(
          'ҮГИЙН ХААН · кроссворд',
          style: TextStyle(
            color: Pal.gold,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 20),
        _dailyCard(context, d),
        const SizedBox(height: 24),
        const Text(
          'Бүх түвшин',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Pal.ink,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < puzzles.length; i++) ...[
          _puzzleCard(context, i),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _dailyCard(BuildContext context, int d) {
    final p = puzzles[d];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Pal.blue,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Pal.gold, width: 2.5),
        boxShadow: [BoxShadow(color: Pal.blue.withAlpha(70), blurRadius: 16)],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '☀ ӨДРИЙН ДААЛГАВАР',
                  style: TextStyle(
                    color: Pal.goldSoft,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  p.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  Store.isDone(d)
                      ? '✓ Дууссан · ${mmss(Store.best(d) ?? 0)}'
                      : '${p.clues.length} асуулт',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Pal.gold,
              foregroundColor: Pal.ink,
            ),
            onPressed: () => _open(context, d),
            child: const Text('Эхлэх'),
          ),
        ],
      ),
    );
  }

  Widget _puzzleCard(BuildContext context, int i) {
    final p = puzzles[i];
    final done = Store.isDone(i);
    final locked = !Store.isUnlocked(i);
    return Material(
      color: Colors.white.withAlpha(locked ? 110 : 190),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: locked
            ? () {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text('Түвшин $i-ийг эхлээд дуусгана уу'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
              }
            : () => _open(context, i),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: locked
                  ? Colors.black26
                  : (done ? Pal.green : Pal.blue.withAlpha(110)),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: locked ? Colors.black38 : Pal.blue,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: locked ? Colors.black26 : Pal.gold,
                    width: 2,
                  ),
                ),
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(
                    color: Pal.goldSoft,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Pal.ink,
                      ),
                    ),
                    Text(
                      locked
                          ? 'Өмнөх түвшнийг дуусгана уу'
                          : (done
                                ? '✓ Дууссан · ${mmss(Store.best(i) ?? 0)}'
                                : '${p.clues.length} асуулт'),
                      style: TextStyle(
                        color: done ? Pal.green : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              locked
                  ? const Icon(Icons.lock_rounded, color: Colors.black38)
                  : starRow(Store.stars(i)),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════ Таб 2: Амжилт ═════════════
class StatsTab extends StatelessWidget {
  const StatsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final n = puzzles.length;
    final doneCount = [for (var i = 0; i < n; i++) i]
        .where(Store.isDone)
        .length;
    final starList = [for (var i = 0; i < n; i++) Store.stars(i)];
    final totalStars = starList.fold<int>(0, (a, b) => a + b);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        const Text(
          'Миний амжилт',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: Pal.blue,
          ),
        ),
        const SizedBox(height: 16),
        _box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Дууссан түвшин: $doneCount / $n',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: doneCount / n,
                  minHeight: 12,
                  color: Pal.gold,
                  backgroundColor: Pal.blue.withAlpha(30),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _tile('⭐', '$totalStars / ${n * 3}', 'Нийт од')),
            const SizedBox(width: 12),
            Expanded(child: _tile('🪙', '${Store.coins}₮', 'Мөнгө')),
          ],
        ),
        const SizedBox(height: 12),
        _box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Түвшин тус бүрийн од',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 120,
                child: CustomPaint(
                  size: Size.infinite,
                  painter: StarBarsPainter(starList),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (var i = 0; i < n; i++)
                    Expanded(
                      child: Text(
                        '${i + 1}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Шилдэг хугацаа',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < n; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(child: Text(puzzles[i].name)),
                      Text(
                        Store.best(i) == null ? '—' : mmss(Store.best(i)!),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Pal.blue,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _box(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white.withAlpha(190),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Pal.gold.withAlpha(160), width: 1.5),
    ),
    child: child,
  );

  Widget _tile(String icon, String value, String label) => _box(
    Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 26)),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Pal.blue,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.black54)),
      ],
    ),
  );
}

class StarBarsPainter extends CustomPainter {
  final List<int> values;
  StarBarsPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / values.length;
    final bw = slot * 0.45;
    for (var i = 0; i < values.length; i++) {
      final x = slot * i + (slot - bw) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 0, bw, size.height),
          const Radius.circular(8),
        ),
        Paint()..color = Pal.blue.withAlpha(28),
      );
      final h = size.height * values[i] / 3;
      if (h > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, size.height - h, bw, h),
            const Radius.circular(8),
          ),
          Paint()..color = Pal.gold,
        );
      }
    }
  }

  @override
  bool shouldRepaint(StarBarsPainter old) => true;
}

// ═════════════ Таб 3: Тохиргоо (Form) ═════════════
class SettingsTab extends StatefulWidget {
  final VoidCallback onChanged;
  const SettingsTab({super.key, required this.onChanged});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  final _form = GlobalKey<FormState>();
  final _nameCtl = TextEditingController(text: Store.name);

  @override
  void dispose() {
    _nameCtl.dispose();
    super.dispose();
  }

  void _save() {
    if (_form.currentState!.validate()) {
      Store.name = _nameCtl.text.trim();
      widget.onChanged();
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Нэр хадгалагдлаа')));
    }
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Pal.paper,
        title: const Text('Бүгдийг арилгах уу?'),
        content: const Text('Явц, од, мөнгө, нэр бүгд устана.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Болих'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Арилгах', style: TextStyle(color: Pal.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await Store.clear();
      _nameCtl.clear();
      widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        const Text(
          'Тохиргоо',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: Pal.blue,
          ),
        ),
        const SizedBox(height: 16),
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _nameCtl,
                decoration: const InputDecoration(
                  labelText: 'Тоглогчийн нэр',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person_rounded),
                ),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return 'Нэрээ оруулна уу';
                  if (t.length > 16) return '16 тэмдэгтээс ихгүй байна';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Pal.blue),
                  onPressed: _save,
                  child: const Text('Хадгалах'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(190),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Pal.gold.withAlpha(160), width: 1.5),
          ),
          child: const Text(
            'Сануулга: нэг үсэг $letterCost₮, нэг үг $wordCost₮. '
            'Түвшин анх дуусгахад +$winReward₮ шагнал.\n'
            'Од: 90 сек-д 3★, 180 сек-д 2★, бусад 1★.',
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Pal.red,
            side: const BorderSide(color: Pal.red),
          ),
          onPressed: _reset,
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Бүх өгөгдлийг арилгах'),
        ),
      ],
    );
  }
}

// ═════════════ Тоглоомын дэлгэц ═════════════
class GameScreen extends StatefulWidget {
  final int index;
  const GameScreen({super.key, required this.index});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const kbRows = ['ФЦУЖЭНГШҮЗКЪ', 'ЙЫБӨАХРОЛДП', 'ЯЧЁСМИТЬВЮЕЩ'];
  late final GameController ctrl = GameController(widget.index);

  @override
  void initState() {
    super.initState();
    ctrl.onMessage = _snack;
    ctrl.onWin = _showWin;
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(m),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _showWin() {
    if (!mounted) return;
    final i = widget.index;
    final name = Store.name;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: Pal.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Pal.gold, width: 2.5),
        ),
        title: Text(
          name.isEmpty ? 'Баяр хүргэе!' : 'Баяр хүргэе, $name!',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Pal.blue, fontWeight: FontWeight.w900),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            starRow(ctrl.stars, size: 42),
            const SizedBox(height: 10),
            Text('Хугацаа: ${mmss(ctrl.seconds)}'),
            if (ctrl.firstClear) const Text('+$winReward₮ шагнал'),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Цэс рүү'),
          ),
          if (i + 1 < puzzles.length)
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Pal.blue),
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => GameScreen(index: i + 1)),
                );
              },
              child: const Text('Дараагийн'),
            ),
        ],
      ),
    );
  }

  void _showClues() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Pal.paper,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        Widget section(String title, Dir dir) {
          final list = ctrl.puzzle.clues.where((c) => c.dir == dir).toList()
            ..sort((a, b) => a.no.compareTo(b.no));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Pal.gold,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              for (final c in list)
                ListTile(
                  dense: true,
                  selected: c == ctrl.current,
                  selectedTileColor: Pal.goldSoft,
                  leading: Text(
                    '${c.no}',
                    style: const TextStyle(
                      color: Pal.red,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                  title: Text(c.text),
                  trailing: ctrl.clueSolved(c)
                      ? const Icon(Icons.check_circle, color: Pal.green)
                      : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    ctrl.jumpTo(c);
                  },
                ),
            ],
          );
        }

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (_, sc) => ListView(
            controller: sc,
            children: [
              section('ХӨНДЛӨН', Dir.across),
              section('БОСОО', Dir.down),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: ctrl,
            builder: (context, _) => Column(
              children: [
                _header(),
                _progress(),
                Expanded(child: _grid()),
                _clueCard(),
                _actions(),
                _keyboard(),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 26, 14, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: Pal.blue),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${ctrl.puzzle.clues.length} АСУУЛТ',
                  style: const TextStyle(
                    color: Pal.gold,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  ctrl.puzzle.name,
                  style: const TextStyle(
                    color: Pal.blue,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Pal.blue,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '⏱ ${mmss(ctrl.seconds)}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _progress() {
    final total = ctrl.puzzle.solution.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ctrl.typed.length / total,
                minHeight: 8,
                color: Pal.gold,
                backgroundColor: Pal.blue.withAlpha(30),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text('🪙 ${Store.coins}₮', style: const TextStyle(color: Pal.ink)),
        ],
      ),
    );
  }

  Widget _grid() {
    final pz = ctrl.puzzle;
    return LayoutBuilder(
      builder: (_, c) {
        final size = min(
          54.0,
          min((c.maxWidth - 16) / pz.cols, (c.maxHeight - 8) / pz.rows),
        );
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var r = 0; r < pz.rows; r++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var col = 0; col < pz.cols; col++)
                      _cell(Point<int>(col, r), size),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _cell(Point<int> p, double size) {
    if (!ctrl.puzzle.solution.containsKey(p)) {
      return SizedBox(width: size, height: size);
    }
    final isCursor = ctrl.cursor == p;
    final inWord = ctrl.current.cells.contains(p);
    final bad = ctrl.mistakes.contains(p);
    final no = ctrl.puzzle.numbers[p];
    final locked = ctrl.isLocked(p);
    final fill = isCursor
        ? Pal.blue
        : (inWord
              ? Pal.goldSoft
              : (locked ? const Color(0xFFE8DCBA) : Pal.cell));
    final border = bad
        ? Pal.red
        : (isCursor
              ? Pal.blue
              : (inWord
                    ? Pal.gold
                    : (locked
                          ? Pal.blue.withAlpha(170)
                          : Pal.blue.withAlpha(110))));
    return GestureDetector(
      onTap: () => ctrl.tapCell(p),
      child: SizedBox(
        width: size,
        height: size,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: border, width: bad ? 2.5 : 1.6),
            ),
            child: Stack(
              children: [
                if (no != null)
                  Positioned(
                    left: 3,
                    top: 1,
                    child: Text(
                      '$no',
                      style: TextStyle(
                        fontSize: size * 0.24,
                        fontWeight: FontWeight.w900,
                        color: isCursor ? Pal.goldSoft : Pal.red,
                      ),
                    ),
                  ),
                Center(
                  child: Text(
                    ctrl.typed[p] ?? '',
                    style: TextStyle(
                      fontSize: size * 0.5,
                      fontWeight: FontWeight.w800,
                      color: bad
                          ? Pal.red
                          : (isCursor ? Colors.white : Pal.ink),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _clueCard() {
    final c = ctrl.current;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(210),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Pal.gold, width: 1.8),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: () => ctrl.step(-1),
              icon: const Icon(Icons.chevron_left_rounded, color: Pal.blue),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${c.no} · ${c.dir == Dir.across ? 'Хөндлөн' : 'Босоо'} · ${c.answer.length} үсэг',
                    style: const TextStyle(
                      color: Pal.red,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    c.text,
                    style: const TextStyle(
                      color: Pal.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => ctrl.step(1),
              icon: const Icon(Icons.chevron_right_rounded, color: Pal.blue),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actions() {
    Widget chip(String t, VoidCallback f) => ActionChip(
      label: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
      backgroundColor: Pal.goldSoft,
      side: const BorderSide(color: Pal.gold),
      onPressed: f,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          chip('💡 Үсэг $letterCost₮', ctrl.revealLetter),
          chip('✨ Үг $wordCost₮', ctrl.revealWord),
          chip('📋 Асуултууд', _showClues),
        ],
      ),
    );
  }

  Widget _keyboard() {
    final w = MediaQuery.of(context).size.width;
    final kw = min(44.0, (w - 16) / 13 - 4);

    Widget key(Widget child, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.all(2),
      child: SizedBox(
        width: kw,
        height: 44,
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Pal.blue.withAlpha(120)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: Center(child: child),
          ),
        ),
      ),
    );

    return Column(
      children: [
        for (var r = 0; r < kbRows.length; r++)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final ch in kbRows[r].split(''))
                key(
                  Text(
                    ch,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Pal.blue,
                    ),
                  ),
                  () => ctrl.type(ch),
                ),
              if (r == kbRows.length - 1)
                key(
                  const Icon(
                    Icons.backspace_outlined,
                    color: Pal.red,
                    size: 18,
                  ),
                  ctrl.erase,
                ),
            ],
          ),
      ],
    );
  }
}
