part of '../stint_styled.dart';

/// The last place: what somebody likes better in another way.
extension _Settings on _WorkspaceState {
  Widget settings() {
    final settings = model.settings;
    final name = model.personName('maya');
    return _Page(
      title: words.settings,
      actions: [commandButton],
      maxWidth: 620,
      child: _Stack(
        children: [
          StyledListSection(
            children: [
              StyledListTile(
                leading: ExcludeSemantics(
                  child: StyledAvatar(name: name, size: 40),
                ),
                title: Text(name),
                subtitle: Text(words.teamName),
              ),
            ],
          ),
          _Section(
            title: words.look,
            child: _LookPicker(settings: settings),
          ),
          _Section(
            title: words.preferences,
            child: _Stack(
              spacing: 14,
              children: [
                StyledSelect(
                  labelText: words.appearance,
                  value: settings.appearance,
                  options: {
                    for (final appearance in Appearance.values)
                      appearance: words.appearanceName(appearance),
                  },
                  onChanged: (appearance) =>
                      settings.update(() => settings.appearance = appearance),
                ),
                StyledSelect<double>(
                  labelText: words.textSize,
                  value: settings.scale ?? 0,
                  options: {
                    0: words.system,
                    for (final scale in [1.0, 1.5, 2.0])
                      scale: words.percent(scale),
                  },
                  onChanged: (scale) => settings.update(
                    () => settings.scale = scale == 0 ? null : scale,
                  ),
                ),
                StyledSelect(
                  labelText: words.languageLabel,
                  value: settings.language,
                  options: {
                    for (final language in StintLanguage.values)
                      language: language.nativeName,
                  },
                  onChanged: (language) =>
                      settings.update(() => settings.language = language),
                ),
                StyledSelect(
                  labelText: words.density,
                  value: settings.compact,
                  options: {false: words.standard, true: words.compact},
                  onChanged: (isCompact) =>
                      settings.update(() => settings.compact = isCompact),
                ),
              ],
            ),
          ),
          _Section(
            title: words.weekTarget,
            child: StyledRulerPicker(
              value: settings.weekTarget / 60,
              min: 5,
              max: 60,
              majorEvery: 5,
              valueFormat: words.hoursFormat,
              semanticLabel: words.weekTarget,
              onChanged: (hours) => settings.update(
                () => settings.weekTarget = (hours * 60).round(),
              ),
            ),
          ),
          _Section(title: words.about, child: Text(words.aboutDetail)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StyledButton.secondary(
              icon: const Icon(LucideIcons.logOutDir),
              onPressed: _signOut,
              child: Text(words.signOut),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut() async {
    final isSure = await showStyledAlert<bool>(
      context: context,
      title: words.signOutMessage,
      actions: [
        StyledAlertAction(label: words.cancel, value: false),
        StyledAlertAction(
          label: words.signOut,
          value: true,
          isDestructiveAction: true,
        ),
      ],
    );
    if (isSure == true && mounted) model.signIn(false);
  }
}
