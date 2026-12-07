import 'dart:async';

import 'package:app_core/app_core.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import 'display.dart';

/// Small shared pieces built from Forui components.

/// FButton content builder: long labels (Turkish, large text) wrap instead of overflowing the button.
Widget wrapLabel(BuildContext _, FButtonStyle _, TextStyle _, IconThemeData _, FCircularProgressStyle _, Widget? child) =>
    Flexible(child: child!);

/// A toast must never cover an ad. Home has its banner under the header, Calendar at the bottom: toasts open
/// from the top, pushed below the Home banner slot by the toaster padding (see [toastTop]).
const _toastAt = FToastAlignment.topCenter;

void toast(BuildContext context, String text) =>
    showFToast(context: context, alignment: _toastAt, title: Text(text), duration: const Duration(seconds: 3));

/// A toast with an "Undo" button.
void undoToast(BuildContext context, String text, String undo, VoidCallback onUndo) => showFToast(
  context: context,
  alignment: _toastAt,
  title: Text(text),
  duration: const Duration(seconds: 6),
  suffixBuilder: (context, entry) => FButton(
    key: const Key('toast_undo'),
    variant: .outline,
    size: .sm,
    mainAxisSize: MainAxisSize.min,
    onPress: () {
      entry.dismiss();
      onUndo();
    },
    child: Text(undo),
  ),
);

Future<T?> pushPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));

/// Bottom sheet with the page background, a hairline top border and 16 dp padding.
Future<T?> showSheet<T>(BuildContext context, WidgetBuilder builder) => showFSheet<T>(
  context: context,
  side: FLayout.btt,
  mainAxisMaxRatio: null,
  builder: (context) {
    final theme = context.theme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colors.background,
        border: Border(top: BorderSide(color: theme.colors.border)),
        borderRadius: BorderRadius.vertical(top: theme.style.borderRadius.xl.topLeft),
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Gap.lg),
            child: Builder(builder: builder),
          ),
        ),
      ),
    );
  },
);

/// GDD §5: pre-explainer, then the system permission prompt. Asked once, after the first chores are saved
/// (editor, templates or backup import); the Home banner covers a "no".
Future<void> askNotificationsOnce(BuildContext context, AppState s) async {
  if (s.notifAsked || s.notifGranted || s.chores.isEmpty) return;
  final yes = await showAppDialog<bool>(
    context,
    (ctx) => [
      Text(s.tr('notif_perm_why'), style: ctx.theme.typography.body.sm),
      const SizedBox(height: Gap.lg),
      FButton(
        builder: wrapLabel,
        key: const Key('notif_allow'),
        onPress: () => Navigator.pop(ctx, true),
        child: Text(s.tr('notif_allow')),
      ),
      const SizedBox(height: Gap.sm),
      FButton(
        builder: wrapLabel,
        key: const Key('notif_later'),
        variant: .outline,
        onPress: () => Navigator.pop(ctx, false),
        child: Text(s.tr('notif_later')),
      ),
    ],
  );
  if (yes == true) await s.askNotifications();
}

/// A compact pick button (interval, weekday, country). Filled when selected.
class Choice extends StatelessWidget {
  const Choice({super.key, required this.label, required this.selected, required this.onPress});
  final String label;
  final bool selected;
  final VoidCallback onPress;
  @override
  Widget build(BuildContext context) => FButton(
    builder: wrapLabel,
    variant: selected ? .primary : .outline,
    size: .sm,
    selected: selected,
    mainAxisSize: MainAxisSize.min,
    onPress: onPress,
    child: Text(label),
  );
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: Gap.xl, bottom: Gap.sm),
    child: Text(text, style: context.theme.typography.display.sm.copyWith(fontWeight: FontWeight.w700)),
  );
}

/// A footer button with the app's 16 dp screen margin.
class FooterButton extends StatelessWidget {
  const FooterButton({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.md), child: child),
  );
}

Future<T?> showAppDialog<T>(BuildContext context, List<Widget> Function(BuildContext) children) => showFDialog<T>(
  context: context,
  builder: (context, style, animation) => FDialog(
    style: style,
    animation: animation,
    builder: (context, style) => SingleChildScrollView(
      padding: const EdgeInsets.all(Gap.xl),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children(context)),
    ),
  ),
);

/// Arithmetic gate before every external link, store jump and purchase (same rule as app-core, Forui look).
abstract final class Gate {
  static Future<bool> ask(BuildContext context, Localizer l10n) async {
    final seed = DateTime.now().microsecondsSinceEpoch;
    final a = 6 + seed % 7, b = 4 + (seed ~/ 7) % 6;
    final ok = await showAppDialog<bool>(context, (_) => [_GateForm(l10n: l10n, a: a, b: b)]);
    return ok ?? false;
  }

  static Future<void> openExternal(BuildContext context, Localizer l10n, Uri uri) async {
    if (await ask(context, l10n)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _GateForm extends StatefulWidget {
  const _GateForm({required this.l10n, required this.a, required this.b});
  final Localizer l10n;
  final int a, b;
  @override
  State<_GateForm> createState() => _GateFormState();
}

class _GateFormState extends State<_GateForm> {
  final ctrl = TextEditingController();
  bool wrong = false;

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.l10n;
    final type = context.theme.typography;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.t('core.gate_title'), style: type.display.lg.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: Gap.sm),
        Text(l.t('core.gate_body', {'a': '${widget.a}', 'b': '${widget.b}'}), style: type.body.sm),
        const SizedBox(height: Gap.md),
        FTextField(
          key: const Key('gate_input'),
          control: .managed(controller: ctrl),
          keyboardType: TextInputType.number,
          autofocus: true,
          error: wrong ? Text(l.t('core.gate_wrong')) : null,
        ),
        const SizedBox(height: Gap.lg),
        // Side by side, so both stay above the number keyboard on short screens.
        Row(
          children: [
            Expanded(
              child: FButton(
                builder: wrapLabel,
                variant: .outline,
                onPress: () => Navigator.of(context).pop(false),
                child: Text(l.t('core.cancel')),
              ),
            ),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: FButton(
                builder: wrapLabel,
                key: const Key('gate_ok'),
                onPress: () {
                  if (int.tryParse(ctrl.text.trim()) == widget.a + widget.b) {
                    Navigator.of(context).pop(true);
                  } else {
                    setState(() => wrong = true);
                  }
                },
                child: Text(l.t('core.ok')),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
