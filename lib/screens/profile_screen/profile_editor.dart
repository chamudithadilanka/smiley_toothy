part of 'profile_screen.dart';

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.title, {this.saving = false});
  final String title;
  final bool saving;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: _Heading(title)),
      IconButton(
        tooltip: localization.t('cancel'),
        onPressed: saving ? null : () => Navigator.pop(context),
        icon: const Icon(Icons.close_rounded),
      ),
    ],
  );
}

class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker();

  @override
  Widget build(BuildContext context) {
    final look = ProfileLook.from(HivService.getUser()?.gender);
    final selected = HivService.getAvatarIndex().clamp(
      0,
      kAvatarOptions.length - 1,
    );
    return Column(
      children: [
        _SheetTitle(localization.t('choose_avatar')),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (_, constraints) {
            final columns = constraints.maxWidth >= 260 ? 4 : 2;
            final size = (constraints.maxWidth - (columns - 1) * 10) / columns;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (int i = 0; i < kAvatarOptions.length; i++)
                  Semantics(
                    button: true,
                    selected: selected == i,
                    label: "${localization.t('profile')} ${i + 1}",
                    child: Material(
                      color: selected == i ? look.border : look.paper,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side:
                            selected == i
                                ? BorderSide(color: look.primary, width: 2)
                                : BorderSide.none,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: ValueKey('avatar-$i'),
                        onTap: () => Navigator.pop(context, i),
                        child: SizedBox.square(
                          dimension: size,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: Padding(
                                  padding: const EdgeInsets.all(7),
                                  child: ToothOutfit(
                                    look: look,
                                    asset: avatarAssetForIndex(i),
                                  ),
                                ),
                              ),
                              if (selected == i)
                                Positioned(
                                  bottom: 3,
                                  right: 3,
                                  child: Icon(
                                    Icons.check_circle,
                                    color: look.primary,
                                    size: 19,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ProfileEditor extends StatefulWidget {
  const _ProfileEditor({required this.user});
  final UserModel user;

  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  final _form = GlobalKey<FormState>();
  late final _first = TextEditingController(text: widget.user.name);
  late final _last = TextEditingController(text: widget.user.lastName);
  late final _age = TextEditingController(text: widget.user.age.toString());
  late String _gender = widget.user.gender;
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _age.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await HivService.saveUser(
        UserModel(
          playerId: widget.user.playerId,
          name: _first.text.trim(),
          lastName: _last.text.trim(),
          age: int.parse(_age.text),
          gender: _gender,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final t = localization.t;
    InputDecoration decoration(String label) => InputDecoration(
      labelText: t(label),
      errorMaxLines: 3,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
    Widget entry(
      String label,
      TextEditingController controller, {
      bool age = false,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !_saving,
        decoration: decoration(label),
        keyboardType: age ? TextInputType.number : TextInputType.name,
        textCapitalization:
            age ? TextCapitalization.none : TextCapitalization.words,
        inputFormatters: age ? [FilteringTextInputFormatter.digitsOnly] : null,
        textInputAction: age ? TextInputAction.done : TextInputAction.next,
        validator: (raw) {
          final value = raw?.trim() ?? '';
          if (!age) {
            return controller == _first && value.isEmpty
                ? t('name_required')
                : null;
          }
          final number = int.tryParse(value);
          return number == null || number < 1 || number > 120
              ? t('valid_age')
              : null;
        },
      ),
    );
    return PopScope(
      canPop: !_saving,
      child: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetTitle(t('edit_profile'), saving: _saving),
            const SizedBox(height: 14),
            entry('first_name', _first),
            entry('optional_last_name', _last),
            entry('age', _age, age: true),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              isExpanded: true,
              decoration: decoration('optional_gender').copyWith(
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(6),
                  child: SizedBox.square(
                    dimension: 36,
                    child: ToothOutfit(
                      look: ProfileLook.from(_gender),
                      asset: avatarAssetForIndex(HivService.getAvatarIndex()),
                    ),
                  ),
                ),
              ),
              items: [
                for (final value in {'Male', 'Female', '', widget.user.gender})
                  DropdownMenuItem(
                    value: value,
                    child: Text(
                      _genderLabel(value),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged:
                  _saving
                      ? null
                      : (value) {
                        if (value != null) setState(() => _gender = value);
                      },
            ),
            if (_failed)
              Text(t('save_failed'), style: const TextStyle(color: _danger)),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: ProfileLook.from(_gender).primary,
                minimumSize: const Size.fromHeight(50),
              ),
              child: Text(t(_saving ? 'loading' : 'save')),
            ),
          ],
        ),
      ),
    );
  }
}
