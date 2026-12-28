import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'drawing.dart';
import 'drawing.dart' as drawings show endingOf;

/// Something in the chat.
sealed class Message {}

/// What somebody has written.
class Written extends Message {
  Written(this.text);

  final String text;
}

/// What somebody has said.
class Spoken extends Message {
  Spoken(this.levels, this.duration);

  /// How loud it was, from 0 to 1, from the start to the end.
  final List<double> levels;

  final Duration duration;
}

/// What Daisy says. It grows as long as she works on it.
class Answer extends Message {
  Answer(this.text, {this.steps = const [], this.before, this.drawing});

  final String text;

  /// What she has to do before she can say that.
  final List<String> steps;

  /// What she has cut out, and what it was before.
  final Drawing? before, drawing;

  int _stepsDone = 0, _letters = 0;
  bool _isComplete = false, _isStopped = false;

  /// How many of the [steps] are behind her.
  int get stepsDone => _stepsDone;

  /// What she has said so far.
  String get textSoFar => text.substring(0, _letters);

  /// Whether nothing else comes.
  bool get isDone => _isComplete || _isStopped;

  /// Whether somebody didn't want to wait.
  bool get isStopped => _isStopped;

  /// Whether the drawing is there.
  bool get showsDrawing => drawing != null && _letters == text.length;
}

/// Somebody to talk to about shapes. [orderFrom] is all that she knows.
class Daisy extends ChangeNotifier {
  final _messages = <Message>[];
  final _random = Random(4);
  Timer? _timer;
  Drawing? _drawing;

  /// Everything that has been said, from the first to the last.
  late final List<Message> messages = UnmodifiableListView(_messages);

  /// What somebody has asked her last.
  Message? get question =>
      _messages.where((message) => message is! Answer).lastOrNull;

  /// What she works on.
  Answer? get answer => switch (_messages.lastOrNull) {
    final Answer answer when !answer.isDone => answer,
    _ => null,
  };

  bool get isBusy => _timer?.isActive ?? false;

  /// How many shapes she has cut out.
  int get shapes =>
      _messages.whereType<Answer>().where((it) => it.showsDrawing).length;

  /// What somebody could ask for next. While she is busy, there is nothing.
  List<String> get ideas => isBusy ? const [] : ideasFor(_drawing);

  /// How these [words] could go on.
  String? endingOf(String words) => drawings.endingOf(words, now: _drawing);

  /// What would come out of these [words], if she knows what to do.
  Drawing? preview(String words) => orderFrom(words, now: _drawing)?.drawing;

  /// She says something first.
  void greet() {
    if (_messages.isNotEmpty) return;
    _begin(
      Answer('Hi, I am Daisy! I cut shapes out of paper. What would you like?'),
    );
  }

  /// Somebody has written something.
  void read(String text) {
    if (isBusy) stop();
    _messages.add(Written(text));
    _answerTo(
      text,
      otherwise:
          'I only know a few words. Try a star, a heart or a cloud, in any '
          'color of the rainbow.',
    );
  }

  /// Somebody has said something. She can't hear it, so she has to guess.
  void hear(Spoken message) {
    if (isBusy) stop();
    _messages.add(message);
    final words = ideasFor(_drawing).last;
    _answerTo(words, before: 'I have no ears, so I am guessing. ');
  }

  void _answerTo(String words, {String before = '', String otherwise = ''}) {
    final order = orderFrom(words, now: _drawing);
    if (order == null) return _begin(Answer(otherwise));
    _begin(
      Answer(
        '$before${order.answer}',
        steps: order.steps,
        before: _drawing,
        drawing: order.drawing,
      ),
    );
    _drawing = order.drawing;
  }

  void _begin(Answer answer) {
    _timer?.cancel();
    _messages.add(answer);
    _wait(700);
    notifyListeners();
  }

  void _wait(int milliseconds) =>
      _timer = Timer(Duration(milliseconds: milliseconds), _goOn);

  /// Does the next bit of the answer.
  void _goOn() {
    final answer = this.answer!;
    if (answer._stepsDone < answer.steps.length) {
      answer._stepsDone++;
      _wait(answer._stepsDone < answer.steps.length ? 900 : 350);
    } else if (answer._letters < answer.text.length) {
      answer._letters = min(
        answer._letters + 4 + _random.nextInt(8),
        answer.text.length,
      );
      final isSaid = answer._letters == answer.text.length;
      // A drawing needs a moment to come.
      _wait(isSaid ? (answer.showsDrawing ? 900 : 300) : 70);
    } else {
      answer._isComplete = true;
    }
    notifyListeners();
  }

  /// Somebody doesn't want to wait any longer.
  void stop() {
    _timer?.cancel();
    final answer = this.answer?.._isStopped = true;
    if (answer != null && !answer.showsDrawing) _drawing = answer.before;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
