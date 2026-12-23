import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/store.dart';
import '../../theme/tg_theme.dart';
import '../../widgets/common.dart';
import 'countries.dart';
import 'intro_art.dart';

const demoNotice = 'Demo app: nothing is sent anywhere. Any phone number of the right length and any 5-digit code will work.';

class _DemoBanner extends StatelessWidget {
  const _DemoBanner(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: context.tg.accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(Icons.science_outlined, color: context.tg.accent),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13, color: context.tg.text))),
        ]),
      );
}

ButtonStyle _primary(BuildContext context) => FilledButton.styleFrom(
      backgroundColor: context.tg.accent,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w500),
    );

/// Welcome carousel; phone, code and name steps are pushed on top.
class AuthFlow extends StatefulWidget {
  const AuthFlow({super.key});
  @override
  State<AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<AuthFlow> {
  final _pages = PageController();
  int _page = 0;

  static const _slides = [
    ('TG', 'A messenger interface to explore.\nEverything happens on your device.'),
    ('Quick', 'Jump between chats, groups and\nchannels without waiting.'),
    ('Private', 'No account, no server.\nYour words stay in local storage.'),
    ('Organised', 'Folders, saved messages and themes\nkeep things the way you like.'),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(children: [
                      CustomPaint(size: const Size(220, 220), painter: IntroArtPainter(i)),
                      const SizedBox(height: 32),
                      Text(_slides[i].$1, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 12),
                      Text(_slides[i].$2,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, height: 1.4, color: context.tg.secondaryText)),
                    ]),
                  ),
                ),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _slides.length; i++)
                Semantics(
                  button: true,
                  label: 'Page ${i + 1}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _pages.animateToPage(i,
                        duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: i == _page ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                            color: i == _page ? context.tg.accent : context.tg.unreadMuted,
                            borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                  ),
                ),
            ]),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 16),
              child: _DemoBanner(demoNotice),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: FilledButton(
                style: _primary(context),
                onPressed: () => push(context, const PhoneScreen()),
                child: const Text('Start Messaging'),
              ),
            ),
          ]),
        ),
      );
}

/// Null when [digits] is a plausible national number for [country].
String? validatePhone(Country country, String digits) {
  if (digits.isEmpty) return 'Enter your phone number';
  if (digits.length < country.min) return 'Phone number is too short';
  if (digits.length > country.max) return 'Phone number is too long';
  return null;
}

class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});
  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final _phone = TextEditingController();
  Country _country = countries.last;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final digits = _phone.text.replaceAll(' ', '');
    setState(() => _error = validatePhone(_country, digits));
    if (_error != null) return;
    final full = '+${_country.code} $digits';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Is this the correct number?'),
        content: Text('$full\n\nNo SMS or call will be made.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Edit')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes')),
        ],
      ),
    );
    if (ok == true && mounted) push(context, CodeScreen(phone: full));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          const Text('Your phone number',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500)),
          const SizedBox(height: 10),
          Text('Please confirm your country code\nand enter your phone number.',
              textAlign: TextAlign.center, style: TextStyle(color: context.tg.secondaryText)),
          const SizedBox(height: 28),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () async {
              final c = await push<Country>(context, const CountryPickerScreen());
              if (c != null) {
                setState(() {
                  _country = c;
                  _error = null;
                });
              }
            },
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Country', border: OutlineInputBorder()),
              child: Row(children: [
                Expanded(child: Text('${_country.flag}  ${_country.name}', style: const TextStyle(fontSize: 16))),
                Icon(Icons.chevron_right, color: context.tg.secondaryText),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _phone,
            autofocus: true,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9 ]')), LengthLimitingTextInputFormatter(16)],
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _next(),
            style: const TextStyle(fontSize: 18),
            decoration: InputDecoration(
              labelText: 'Phone number',
              prefixText: '+${_country.code}  ',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          const _DemoBanner(demoNotice),
          const SizedBox(height: 20),
          FilledButton(style: _primary(context), onPressed: _next, child: const Text('Continue')),
        ]),
      );
}

const codeLength = 5;

class CodeScreen extends StatefulWidget {
  const CodeScreen({super.key, required this.phone});
  final String phone;
  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _changed(String v) async {
    setState(() {});
    if (v.length != codeLength) return;
    await push(context, NameScreen(phone: widget.phone));
    if (mounted) setState(_code.clear);
  }

  @override
  Widget build(BuildContext context) {
    final text = _code.text;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        Icon(Icons.sms_outlined, size: 72, color: context.tg.accent),
        const SizedBox(height: 16),
        Text(widget.phone,
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        Text('No code was sent. Type any 5 digits to continue.',
            textAlign: TextAlign.center, style: TextStyle(color: context.tg.secondaryText)),
        const SizedBox(height: 28),
        Stack(children: [
          // The real input sits invisibly behind the digit boxes.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _code,
                focusNode: _focus,
                autofocus: true,
                showCursor: false,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(codeLength)],
                onChanged: _changed,
                decoration: const InputDecoration(labelText: 'Login code'),
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              _focus.requestFocus();
              SystemChannels.textInput.invokeMethod<void>('TextInput.show');
            },
            // Shrinks on narrow phones.
            child: Center(
              heightFactor: 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < codeLength; i++)
                Container(
                  width: 46,
                  height: 56,
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: i == text.length ? context.tg.accent : context.tg.unreadMuted,
                        width: i == text.length ? 2 : 1),
                  ),
                  child: Text(i < text.length ? text[i] : '',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500)),
                ),
            ]))),
          ),
        ]),
        const SizedBox(height: 28),
        const _DemoBanner(demoNotice),
      ]),
    );
  }
}

class NameScreen extends StatefulWidget {
  const NameScreen({super.key, required this.phone});
  final String phone;
  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  void _done() {
    final first = _first.text.trim();
    setState(() => _error = first.isEmpty ? 'Enter your first name' : null);
    if (_error != null) return;
    final store = context.store;
    store.updateProfile(name: '$first ${_last.text.trim()}'.trim());
    store.signIn(widget.phone);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          Center(child: Avatar(id: 'me', name: '${_first.text} ${_last.text}', size: 90, icon: _first.text.trim().isEmpty ? Icons.person : null)),
          const SizedBox(height: 16),
          const Text('Your name',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Text('Enter your name. It is saved on this device only.',
              textAlign: TextAlign.center, style: TextStyle(color: context.tg.secondaryText)),
          const SizedBox(height: 24),
          TextField(
            controller: _first,
            autofocus: true,
            maxLength: 32,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() => _error = null),
            decoration: InputDecoration(labelText: 'First name', errorText: _error, counterText: '', border: const OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _last,
            maxLength: 31,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _done(),
            decoration: const InputDecoration(labelText: 'Last name (optional)', counterText: '', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 24),
          FilledButton(style: _primary(context), onPressed: _done, child: const Text('Finish')),
        ]),
      );
}
