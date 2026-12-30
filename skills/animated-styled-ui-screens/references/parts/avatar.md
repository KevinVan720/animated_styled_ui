# Avatar

## `StyledAvatar`

The picture of a person, or the first letters of the name.

```dart
StyledAvatar(name: 'Ada Lovelace', image: NetworkImage(user.photoUrl))
```

The letters are there until the picture is, or if it can't be loaded. Then
the picture fades in.

If the name is also beside it, a screen reader says it twice. In that case,
put the avatar into an `ExcludeSemantics`.

**`StyledAvatar(…)`**

- `required String name`: The whole name. A screen reader says it.
- `ImageProvider? image`: The picture. If somebody gets a new one, the old one stays until it is there.
- `Widget? child`: What is there in place of the letters, such as an `Icon` for a team or a `Text` with other letters. Its size goes with that of the avatar.
- `double size = 40`: How wide and high it is.
- `Style? style`: What it looks like, on top of `StyledThemeData.avatar`.

## `StyledAvatarGroup`

Some people beside each other, such as all that work on something.

```dart
StyledAvatarGroup(
  avatars: [
    for (final member in members)
      StyledAvatar(name: member.name, image: member.photo),
  ],
)
```

Each one covers a part of the one before it. If there are more than `max`,
the last one is the number of all others. A screen reader says all names.

If somebody comes or goes, the others make room. For that, each avatar needs
a name or a key of its own.

**`StyledAvatarGroup(…)`**

- `required List<StyledAvatar> avatars`: Everybody that belongs to it.
- `int max = 4`: How many of them there are to see.
- `String? semanticLabel`: What a screen reader says for all of them, such as "12 members". Otherwise, it says all names.
- `Style? style`: What each of them looks like, on top of `StyledThemeData.avatar`, and also what is around the number. Without this, there is a line in the color of the page around each one.
