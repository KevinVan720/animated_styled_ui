# Breadcrumb

## `StyledBreadcrumb`

Where somebody is, such as in a folder in a folder.

```dart
StyledBreadcrumb(
  crumbs: [
    StyledCrumb(label: 'Files', onPressed: openFiles),
    StyledCrumb(label: 'Pictures', onPressed: openPictures),
    const StyledCrumb(label: 'Summer'),
  ],
)
```

If there is too little space for all of them, those in the middle go into a
menu.

**`StyledBreadcrumb(…)`**

- `required List<StyledCrumb> crumbs`: The pages on the way, from the first one to the one that is open.
- `Style? crumbStyle`: What each of them looks like, on top of `StyledThemeData.crumb`. The page that is open is in the state `WidgetState.selected`.
- `String? semanticLabel`: What a screen reader calls all of them.

## `StyledCrumb`

One of the pages in a `StyledBreadcrumb`.

**`StyledCrumb(…)`**

- `required String label`: Its name.
- `VoidCallback? onPressed`: Goes back to this page. The last one is the page itself, so it doesn't need this.
