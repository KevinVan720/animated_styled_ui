import 'dart:math' as math;

import 'package:animated_styled_ui/src/changing.dart';
import 'package:animated_styled_ui/src/look.dart';
import 'package:animated_styled_ui/src/motions.dart';
import 'package:animated_styled_ui/src/moving_box.dart';
import 'package:animated_styled_ui/src/part.dart';
import 'package:animated_styled_ui/src/part_key.dart';
import 'package:animated_styled_ui/src/room.dart';
import 'package:animated_styled_ui/src/theme.dart';
import 'package:animated_styled_widget/animated_styled_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_core/ui_core.dart'
    show RawWidgetsLocalizations, avatarGroupStep, upperCaseFor;

/// The picture of a person, or the first letters of the name.
///
/// ```dart
/// StyledAvatar(name: 'Ada Lovelace', image: NetworkImage(user.photoUrl))
/// ```
///
/// The letters are there until the picture is, or if it can't be loaded. Then
/// the picture fades in.
///
/// If the name is also beside it, a screen reader says it twice. In that case,
/// put the avatar into an [ExcludeSemantics].
class StyledAvatar extends StatelessWidget {
  /// Creates the picture of a person.
  const StyledAvatar({
    super.key,
    required this.name,
    this.image,
    this.child,
    this.size = 40,
    this.style,
  });

  /// The whole name. A screen reader says it.
  final String name;

  /// The picture. If somebody gets a new one, the old one stays until it is
  /// there.
  final ImageProvider? image;

  /// What is there in place of the letters, such as an [Icon] for a team or a
  /// [Text] with other letters. Its size goes with that of the avatar.
  final Widget? child;

  /// How wide and high it is.
  final double size;

  /// What it looks like, on top of [StyledThemeData.avatar].
  final Style? style;

  @override
  Widget build(BuildContext context) {
    final look = _lookOf(context, size: size, style: style);
    return Semantics(
      image: true,
      label: name,
      child: ExcludeSemantics(
        child: Part(
          look: look,
          child: _Face(this, look: look),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('name', name))
      ..add(DiagnosticsProperty<ImageProvider>('image', image))
      ..add(DoubleProperty('size', size));
  }
}

/// Some people beside each other, such as all that work on something.
///
/// ```dart
/// StyledAvatarGroup(
///   avatars: [
///     for (final member in members)
///       StyledAvatar(name: member.name, image: member.photo),
///   ],
/// )
/// ```
///
/// Each one covers a part of the one before it. If there are more than [max],
/// the last one is the number of all others. A screen reader says all names.
///
/// If somebody comes or goes, the others make room. For that, each avatar needs
/// a name or a key of its own.
class StyledAvatarGroup extends StatefulWidget {
  /// Creates a row of avatars.
  const StyledAvatarGroup({
    super.key,
    required this.avatars,
    this.max = 4,
    this.semanticLabel,
    this.style,
  }) : assert(max > 0);

  /// Everybody that belongs to it.
  final List<StyledAvatar> avatars;

  /// How many of them there are to see.
  final int max;

  /// What a screen reader says for all of them, such as "12 members". Otherwise,
  /// it says all names.
  final String? semanticLabel;

  /// What each of them looks like, on top of [StyledThemeData.avatar], and also
  /// what is around the number. Without this, there is a line in the color of
  /// the page around each one.
  final Style? style;

  @override
  State<StyledAvatarGroup> createState() => _StyledAvatarGroupState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<StyledAvatar>('avatars', avatars))
      ..add(IntProperty('max', max))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }
}

/// Somebody in a group, or the number of all others.
class _Seat {
  _Seat(this.key, this.avatar);

  final Object key;

  /// Who is there. Without anybody, it is the number.
  final StyledAvatar? avatar;

  /// Whether it has only come later, or is on its way out.
  bool isNew = false, isGoing = false;
}

class _StyledAvatarGroupState extends State<StyledAvatarGroup> {
  /// Everything there is to see, from the first to the last one.
  late List<_Seat> _seats = _findSeats();

  /// How many others there are, or have been while that goes away.
  int _others = 0;

  /// All that there should be.
  List<_Seat> _findSeats() {
    final StyledAvatarGroup(:avatars, :max) = widget;
    if (avatars.length > max) _others = avatars.length - max;
    // Two people can have the same name.
    final times = <Object, int>{};
    (Object, int) keyOf(StyledAvatar avatar) {
      final key = avatar.key ?? avatar.name;
      return (key, times[key] = (times[key] ?? 0) + 1);
    }

    return [
      for (final avatar in avatars.take(max)) _Seat(keyOf(avatar), avatar),
      if (avatars.length > max) _Seat(#others, null),
    ];
  }

  @override
  void didUpdateWidget(StyledAvatarGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = _seats, seats = _findSeats();
    int indexIn(List<_Seat> seats, _Seat seat) =>
        seats.indexWhere((other) => other.key == seat.key);
    for (final seat in seats) {
      seat.isNew = indexIn(before, seat) < 0;
    }
    // Whoever goes away stays behind the same one until then.
    for (final (index, seat) in before.indexed) {
      if (indexIn(seats, seat) >= 0) continue;
      final place = index == 0 ? 0 : indexIn(seats, before[index - 1]) + 1;
      seats.insert(place, seat..isGoing = true);
    }
    _seats = seats;
  }

  @override
  Widget build(BuildContext context) {
    final StyledAvatarGroup(:avatars, :semanticLabel) = widget;
    final words = RawWidgetsLocalizations.of(context);
    final staying = [
      for (final seat in _seats)
        if (!seat.isGoing) seat,
    ];
    final looks = {for (final seat in _seats) seat: _lookFor(seat)};
    // The widest letters say how far everybody is from the next one.
    var share = _share;
    for (final seat in staying) {
      if (seat == staying.last) break;
      final free = _Letters.freeIn(context, seat.avatar!, look: looks[seat]!);
      share = math.max(share, free);
    }
    return Semantics(
      container: true,
      image: true,
      label:
          semanticLabel ??
          [for (final avatar in avatars) avatar.name].join(words.listSeparator),
      child: ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final seat in _seats)
                _build(
                  seat,
                  look: looks[seat]!,
                  share: seat == staying.firstOrNull ? 1 : share,
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// How much of somebody is free if somebody else is on top.
  static const _share = 0.8;

  Style _lookFor(_Seat seat) {
    final StyledAvatarGroup(:avatars, :style) = widget;
    final avatar = seat.avatar;
    return _lookOf(
      context,
      size: (avatar ?? avatars.firstOrNull)?.size ?? 40,
      style: switch ((style, avatar?.style)) {
        (final all?, final own?) => all.merge(own),
        (final all, final own) => own ?? all,
      },
      isInGroup: true,
    );
  }

  Widget _build(_Seat seat, {required Style look, required double share}) {
    final _Seat(:avatar, :isNew, :isGoing) = seat;
    return Room(
      key: PartKey(seat.key),
      isOpen: !isGoing,
      startsClosed: isNew,
      share: share,
      // Each one is on top of the one before it. While the first one comes or
      // goes, it is below the next one instead.
      alignment: seat == _seats.first && (isNew || isGoing)
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      motion: look.motion,
      child: MovingBox(
        style: look,
        startsHidden: isNew,
        hidden: isGoing,
        onEnd: isGoing ? () => setState(() => _seats.remove(seat)) : null,
        child: avatar == null
            ? _Number(_others, look: look)
            : _Face(avatar, look: look),
      ),
    );
  }
}

/// What the round box around a picture or some letters looks like.
///
/// In a group, it covers a part of another one, so there is a line between them.
Style _lookOf(
  BuildContext context, {
  required double size,
  required Style? style,
  bool isInGroup = false,
}) {
  final base = BaseLook.of(context);
  return lookOf(
    context,
    base: base,
    plain: Style(
      width: size,
      height: size,
      color: BaseLook.blend(base.tint(0.12), base.page),
      shape: const CircleBorder(),
      side: !isInGroup
          ? null
          : BorderSide(
              color: base.page,
              width: 2,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
      clipBehavior: Clip.antiAlias,
      textStyle: TextStyle(color: base.ink, fontWeight: FontWeight.w500),
      motion: base.motion,
      hidden: isInGroup ? const Style(opacity: 0, scale: 0.5) : null,
    ),
    part: (theme) => theme.avatar,
    own: style,
  );
}

/// How many people there is no place for.
class _Number extends StatelessWidget {
  const _Number(this.count, {required this.look});

  final int count;
  final Style look;

  @override
  Widget build(BuildContext context) {
    final text = '+${RawWidgetsLocalizations.of(context).formatDecimal(count)}';
    return SizedBox.expand(
      child: Changing(
        value: text,
        order: count,
        motion: look.motion,
        child: _Letters(
          look: look,
          // The plus is always on the left.
          child: Text(text, textDirection: TextDirection.ltr),
        ),
      ),
    );
  }
}

/// The picture of somebody, or the first letters of the name until it is there.
class _Face extends StatefulWidget {
  const _Face(this.avatar, {required this.look});

  final StyledAvatar avatar;
  final Style look;

  @override
  State<_Face> createState() => _FaceState();
}

class _FaceState extends State<_Face> {
  /// The picture that is there.
  ImageProvider? _picture;

  /// The one that isn't there yet, and what doesn't wait for it any more.
  ImageStream? _coming;
  VoidCallback? _stopWaiting;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(_Face oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Nobody gets the picture of somebody else, not even for a moment.
    final StyledAvatar(:name, :image) = widget.avatar;
    if (name != oldWidget.avatar.name && image != _picture) _picture = null;
    // One that can't be loaded isn't asked for again each time.
    if (image != oldWidget.avatar.image) _load();
  }

  void _load() {
    final image = widget.avatar.image;
    if (image == null || image == _picture) {
      _stopWaiting?.call();
      _picture = image;
      return;
    }
    final stream = image.resolve(createLocalImageConfiguration(context));
    if (stream.key == _coming?.key) return;
    _stopWaiting?.call();

    var isBuilding = true;
    void show(ImageProvider? picture) {
      if (isBuilding) {
        _picture = picture;
      } else {
        setState(() => _picture = picture);
      }
    }

    late final ImageStreamListener listener;
    void stop() {
      stream.removeListener(listener);
      _coming = null;
      _stopWaiting = null;
    }

    listener = ImageStreamListener(
      (info, _) {
        info.dispose();
        show(image);
        // From then on, the box that paints it listens to it.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_coming == stream) stop();
        });
      },
      // The app can find out about that by itself. Here, it isn't an error.
      onError: (_, _) => show(null),
    );
    _coming = stream;
    _stopWaiting = stop;
    stream.addListener(listener);
    isBuilding = false;
  }

  @override
  void dispose() {
    _stopWaiting?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final picture = _picture;
    final StyledAvatar(:name, :child) = widget.avatar;
    final initials = _initialsOf(name, Localizations.maybeLocaleOf(context));
    final motion = widget.look.motion ?? const StyleMotion.spring();
    return Stack(
      fit: StackFit.expand,
      children: [
        // Also below a picture, the letters say where the line of a text is that
        // is beside them.
        MovingBox(
          startsHidden: picture != null,
          hidden: picture != null,
          style: Style(
            motion: motionIn(context, motion),
            hidden: const Style(opacity: 0),
          ),
          child: Changing(
            value: Changing.valueOf(child) ?? initials,
            motion: motion,
            child: _Letters(look: widget.look, child: child ?? Text(initials)),
          ),
        ),
        Changing(
          value: picture,
          motion: motion,
          child: picture == null
              ? const SizedBox.expand()
              : DecoratedBox(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: picture,
                      fit: BoxFit.cover,
                      onError: (_, _) {},
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// Some letters or an icon in an avatar. Their size goes with that of it.
class _Letters extends StatelessWidget {
  const _Letters({required this.look, required this.child});

  final Style look;
  final Widget child;

  /// A style can also have a font size. Then they stay like that, as long as
  /// there is enough space.
  static bool _isFitting(Style look) => look.textStyle?.fontSize == null;

  /// How much of an [avatar] in a group has to be free, so that nobody covers a
  /// letter.
  static double freeIn(
    BuildContext context,
    StyledAvatar avatar, {
    required Style look,
  }) {
    final locale = Localizations.maybeLocaleOf(context);
    final (letters, style) = switch (avatar.child) {
      null => (_initialsOf(avatar.name, locale), null),
      Text(:final data?, :final style) => (data, style),
      _ => ('', null),
    };
    final isFitting = _isFitting(look), size = look.width ?? avatar.size;
    final step = avatarGroupStep(
      context,
      step: 0,
      size: size,
      ring: look.side?.strokeOutset ?? 0,
      initials: [
        // In a picture, there aren't any.
        if (avatar.image == null)
          (
            letters,
            const TextStyle()
                .merge(look.textStyle)
                .merge(isFitting ? const TextStyle(fontSize: 38) : null)
                .merge(style),
          ),
      ],
      drawnWidth: (width) => isFitting
          ? width * size / math.max(100, width + 20)
          : width * math.min(1, size / (width + 8)),
    );
    return step / size;
  }

  @override
  Widget build(BuildContext context) {
    final isFitting = _isFitting(look);
    return FittedBox(
      fit: isFitting ? BoxFit.contain : BoxFit.scaleDown,
      child: ConstrainedBox(
        constraints: isFitting
            ? const BoxConstraints(minWidth: 100, minHeight: 100)
            : const BoxConstraints(),
        child: Hug(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isFitting ? 10 : 4),
            // An avatar doesn't grow with the texts, so they can't, either.
            child: MediaQuery.withNoTextScaling(
              child: OtherFont(
                style: TextStyle(fontSize: isFitting ? 38 : null),
                maxLines: 1,
                softWrap: false,
                child: IconsLikeText(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The first letters of the first and the last word of a [name].
String _initialsOf(String name, Locale? locale) {
  // What is in brackets isn't a part of the name.
  final words = [
    for (final word in name.replaceAll(_brackets, ' ').split(_spaces))
      ?word.characters.where(_letter.hasMatch).firstOrNull,
  ];
  if (words.isEmpty) return name.trim().characters.take(1).string;
  final letters = [words.first, if (words.length > 1) words.last];
  return [
    for (final letter in letters)
      // Georgian names don't have capital letters.
      _georgian.hasMatch(letter) ? letter : upperCaseFor(letter, locale),
    // Otherwise, two Arabic letters would look like a word.
  ].join(letters.every(_joining.hasMatch) ? '\u200C' : '');
}

final _brackets = RegExp(r'[(\[{（【].*?[)\]}）】]');
final _spaces = RegExp(r'\s+');

/// A letter or a digit. In Thai and Lao, some vowels are written before the
/// letter that they belong to, so they aren't the first one.
final _letter = RegExp(
  r'^(?!\p{Logical_Order_Exception})[\p{L}\p{N}]',
  unicode: true,
);
final _georgian = RegExp(r'\p{Script=Georgian}', unicode: true);
final _joining = RegExp(
  r'[\p{Script=Arabic}\p{Script=Syriac}\p{Script=Nko}\p{Script=Adlam}'
  r'\p{Script=Mongolian}]',
  unicode: true,
);
