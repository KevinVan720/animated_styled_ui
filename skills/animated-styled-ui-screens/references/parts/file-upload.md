# File upload

## `StyledFileUpload`

A box for files, with a button to choose them, and a list of those that are
there.

```dart
StyledFileUpload(
  labelText: 'Photos',
  hintText: 'Drop your photos here',
  buttonLabel: 'Choose photos',
  onPressed: choosePhotos,
  files: [
    for (final photo in photos)
      StyledUploadFile(name: photo.name, progress: photo.progress),
  ],
  onRemoved: (file) => removePhoto(file.name),
)
```

Your app opens the files of the device, sends them somewhere, and says when
somebody holds one over the box. There are packages for that, such as
`file_selector` and `desktop_drop`.

In a form, put it in a `RawFormField`, like a `StyledSelect`.

**`StyledFileUpload(…)`**

- `required VoidCallback? onPressed`: Lets somebody choose a file. This is called after a tap on the button, or anywhere else in the box. Without it, both are disabled.
- `required String buttonLabel`: What is on the button.
- `bool isDragging = false`: Whether somebody holds a file over the box. Then it is in the state `WidgetState.dragged`.
- `List<StyledUploadFile> files = const []`: The files that are there. If two of them have the same name, the first one of both is still the same after a change.
- `ValueChanged<StyledUploadFile>? onRemoved`: Called when somebody wants to remove a file. Without it, there is no button for that.
- `String? labelText`: What the files are for. It is above the box.
- `String? hintText`: What is in the box above the button.
- `String? helperText`: What helps to choose, such as how large a file can be. It is below the box.
- `String? errorText`: What is wrong. Then this replaces the `helperText`.
- `bool required = false`: Whether there has to be a file. Then the label has an asterisk, and a screen reader says it.
- `Style? style`: What the box looks like, on top of `StyledThemeData.dropZone`. Its `Style.painter` is a `DashedBorder`. With `const StylePainter()`, the border has no gaps.
- `Style? hintStyle`: What the hint and the icon above it look like, on top of `StyledThemeData.fieldHint`.
- `Style? buttonStyle`: What the button looks like, on top of `StyledThemeData.secondaryButton`.
- `Style? fileStyle`: What the row of a file looks like, on top of `StyledThemeData.uploadFile`. If something is wrong with the file, it is in the state `WidgetState.error`. If somebody can open it, it also has the states of a button.
- `Style? labelStyle`: What the label looks like, on top of `StyledThemeData.fieldLabel`.
- `Style? helperStyle`: What the help and the error look like, on top of `StyledThemeData.fieldHelper`. An error is in the state `WidgetState.error`. What is below the name of a file has the same letters.
- `String? semanticLabel`: What a screen reader calls the box, if there is no `labelText`.
- `FocusNode? focusNode`: The focus of the button.

## `StyledUploadFile`

One of the files in a `StyledFileUpload`.

**`StyledUploadFile(…)`**

- `required String name`: What the file is called.
- `int? bytes`: How large it is. This is below its name.
- `String? detailText`: What is below its name instead of its size, such as "1.2 MB · Maya".
- `double? progress`: How much of it has arrived, from 0 to 1. There is a bar for this until all of it is there. Without this, there is none.
- `String? errorText`: What went wrong with it. This replaces what is below its name, and its progress.
- `Widget? leading`: What is at the start of its row, such as a small picture. Without this, it is the icon of a file.
- `VoidCallback? onPressed`: Opens the file. With this, its whole row is a button.

See also [`StyledSelect`](select.md), [`RawFormField`](../raw.md#rawformfield).
