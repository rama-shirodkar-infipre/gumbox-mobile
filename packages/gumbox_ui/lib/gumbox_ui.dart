import 'package:flutter/material.dart';

const leaf = Color(0xff173f32);
const lime = Color(0xffe4f47b);
const paper = Color(0xfff6f6f0);
const muted = Color(0xff59635a);
const line = Color(0xffdee3d8);

class GumboxApp extends StatelessWidget {
  const GumboxApp({super.key, required this.isVendor});
  final bool isVendor;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: isVendor ? 'Gumbox Vendor' : 'Gumbox Customer',
    theme: ThemeData(useMaterial3: true, fontFamily: 'Arial', scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(seedColor: leaf, primary: leaf, surface: Colors.white),
      inputDecorationTheme: InputDecorationTheme(isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xffb9c4b8)))),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: leaf, foregroundColor: Colors.white, minimumSize: const Size(0, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))),
    home: _Login(isVendor: isVendor),
  );
}

class _Brand extends StatelessWidget {
  const _Brand({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    height: 66, padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: line))),
    child: Row(children: [Transform.rotate(angle: -0.15, child: Container(width: 31, height: 31, decoration: BoxDecoration(color: leaf, borderRadius: BorderRadius.circular(9)),
      child: Center(child: Wrap(spacing: 3, runSpacing: 3, children: List.generate(4, (_) => Container(width: 5, height: 5, decoration: BoxDecoration(color: lime, borderRadius: BorderRadius.circular(2)))))))),
      const SizedBox(width: 9), const Text('gumbox', style: TextStyle(color: leaf, fontWeight: FontWeight.w900, fontSize: 26, letterSpacing: -2)),
      const Text('.', style: TextStyle(color: Color(0xff6f9024), fontWeight: FontWeight.w900, fontSize: 26)),
      const SizedBox(width: 12), Expanded(child: Text(label, style: const TextStyle(color: muted, fontSize: 13, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis))]),
  );
}

class _Login extends StatefulWidget {
  const _Login({required this.isVendor});
  final bool isVendor;
  @override
  State<_Login> createState() => _LoginState();
}

class _LoginState extends State<_Login> {
  final email = TextEditingController();
  final password = TextEditingController();
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final vendor = widget.isVendor;
    return Scaffold(body: SafeArea(child: Column(children: [
      _Brand(label: vendor ? 'Vendor App' : 'Customer App'),
      Expanded(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 540), child: ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(gradient: const RadialGradient(center: Alignment.bottomRight, radius: 1.3, colors: [Color(0xff335f4d), leaf]), borderRadius: BorderRadius.circular(20)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(vendor ? 'VENDOR APP' : 'CUSTOMER APP', style: const TextStyle(color: lime, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1.4)), const SizedBox(height: 12), Text(vendor ? 'Manage your service jobs' : 'Book with Gumbox', style: const TextStyle(color: Colors.white, fontSize: 34, height: 1.02, letterSpacing: -1.4, fontWeight: FontWeight.w800)), const SizedBox(height: 12), Text(vendor ? 'Manage applications, availability and earnings.' : 'Explore services, payments and visits.', style: const TextStyle(color: Color(0xffdceadb), height: 1.5))])),
        const SizedBox(height: 14), _Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Sign in', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -.5)), const SizedBox(height: 18),
          const _Label('Email address'), const SizedBox(height: 6), TextField(controller: email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.username], decoration: const InputDecoration()),
          const SizedBox(height: 14), const _Label('Password'), const SizedBox(height: 6), TextField(controller: password, obscureText: true, autofillHints: const [AutofillHints.password], decoration: const InputDecoration()),
          const SizedBox(height: 18), FilledButton(onPressed: () => _unavailable(context, 'Sign-in integration is not available yet.'), child: const Text('Sign in')),
          const SizedBox(height: 10), OutlinedButton(onPressed: () => _unavailable(context, 'Registration is not available in this preview.'), child: Text(vendor ? 'Register as a vendor' : 'Create free account')),
          const SizedBox(height: 10), TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _Preview(isVendor: vendor))), child: const Text('Preview app design')),
        ])),
      ]))))
    ])));
  }
}

void _unavailable(BuildContext context, String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700));
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(19), decoration: BoxDecoration(color: Colors.white, border: Border.all(color: line), borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x09253329), blurRadius: 30, offset: Offset(0, 8))]), child: child);
}

class _Preview extends StatefulWidget {
  const _Preview({required this.isVendor});
  final bool isVendor;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  int index = 0;
  String? subPage;
  final categories = const [('AC service', Icons.ac_unit, Color(0xffe2edf5)), ('Electrical', Icons.electrical_services, Color(0xfff4edcc)), ('Plumbing', Icons.water_drop_outlined, Color(0xffe3eff0)), ('Cleaning', Icons.cleaning_services_outlined, Color(0xffe8edda)), ('Appliances', Icons.kitchen_outlined, Color(0xffede9f4)), ('Carpentry', Icons.handyman_outlined, Color(0xfff5e9de)), ('Pest control', Icons.pest_control_outlined, Color(0xffe9f0df)), ('Painting', Icons.format_paint_outlined, Color(0xfff7e9eb))];
  @override
  Widget build(BuildContext context) {
    final vendor = widget.isVendor;
    final labels = vendor ? ['Overview', 'Jobs', 'Availability', 'More'] : ['Explore', 'Bookings', 'Membership', 'Account'];
    final icons = vendor ? [Icons.home_outlined, Icons.assignment_outlined, Icons.access_time, Icons.grid_view] : [Icons.home_outlined, Icons.assignment_outlined, Icons.star_border, Icons.person_outline];
    return Scaffold(body: SafeArea(child: Column(children: [_Brand(label: vendor ? 'Vendor App' : 'Customer App'),
      Container(width: double.infinity, color: const Color(0xffedf2e7), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7), child: const Text('Design preview · no live data', style: TextStyle(color: muted, fontSize: 12))),
      Expanded(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 540), child: ListView(padding: const EdgeInsets.all(16), children: [
        if (index == 0 && !vendor) ...[_hero('HOME SERVICES · GOA', 'What needs fixing?', 'Book the next available visit or pick a time that suits you.'), const SizedBox(height: 24), const Text('Services', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -.6)), const SizedBox(height: 12),
          GridView.count(crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisSpacing: 7, mainAxisSpacing: 7, childAspectRatio: .95, children: categories.map((c) => Container(decoration: BoxDecoration(color: Colors.white, border: Border.all(color: line), borderRadius: BorderRadius.circular(15)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(width: 43, height: 43, decoration: BoxDecoration(color: c.$3, borderRadius: BorderRadius.circular(12)), child: Icon(c.$2, color: leaf)), const SizedBox(height: 8), Text(c.$1, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))]))).toList()),
          const SizedBox(height: 24), const Text('Popular in Goa', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)), const SizedBox(height: 12), const _Panel(child: Text('Services will appear here when connected to the API.')),
        ] else if (index == 0) ...[_hero('VENDOR APP', 'Your service workspace', 'Manage your availability and assigned visits.'), const SizedBox(height: 24), const Text('Upcoming jobs', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)), const SizedBox(height: 12), const _Panel(child: Text('Jobs will appear here when connected to the API.')),
        ] else ..._screen(vendor),
      ]))))])), bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: (value) => setState(() { index = value; subPage = null; }), backgroundColor: Colors.white, indicatorColor: const Color(0xffe5ebe0), destinations: List.generate(labels.length, (i) => NavigationDestination(icon: Icon(icons[i]), label: labels[i]))));
  }

  List<Widget> _screen(bool vendor) {
    if (index == 1) {
      return [_pageTitle(vendor ? 'VENDOR APP' : 'CUSTOMER APP', vendor ? 'Jobs' : 'My bookings', vendor ? 'Assigned visits are ready to fulfil.' : 'Track confirmed visits and payments.'),
        const _Label('Show bookings'), const SizedBox(height: 6), DropdownButtonFormField<String>(value: 'Upcoming & active', items: const ['Upcoming & active', 'Past visits', 'All bookings'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (_) {}),
        const SizedBox(height: 16), _empty('No bookings in this view.')];
    }
    if (!vendor && index == 2) {
      return [_pageTitle('MEMBERSHIP', 'Choose how you book', 'Create a customer account for free. Choose a service tier on each booking.'),
        _Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_pill('Current plan'), const SizedBox(height: 12), _heading('Gumbox Free'), const SizedBox(height: 8), const Text('₹0 to join. Book Regular or Premium services and track payments and visits.', style: TextStyle(color: muted, height: 1.5))])),
        const SizedBox(height: 14), Container(padding: const EdgeInsets.all(19), decoration: BoxDecoration(color: leaf, borderRadius: BorderRadius.circular(20)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_pill('Optional membership', light: true), const SizedBox(height: 12), const Text('Gumbox Plus', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)), const SizedBox(height: 8), const Text('₹149/month · ₹799/year · ₹50 off Premium bookings.', style: TextStyle(color: Color(0xffdceadb), height: 1.5)), const SizedBox(height: 14), FilledButton(style: FilledButton.styleFrom(backgroundColor: lime, foregroundColor: leaf), onPressed: () => _unavailable(context, 'Membership checkout is not connected.'), child: const Text('Choose term & pay'))])),
        const SizedBox(height: 24), _Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_heading('Membership payments'), const SizedBox(height: 12), _empty('No subscription payments recorded.')]))];
    }
    if (vendor && index == 2) {
      return [_pageTitle('VENDOR APP', 'Availability', 'Set the hours, days and service areas you can cover.'),
        _Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_heading('Availability'), const SizedBox(height: 8), const Text('Working hours and online status will appear here.', style: TextStyle(color: muted)), const SizedBox(height: 14), Wrap(spacing: 8, runSpacing: 8, children: [_action('Go online'), _action('Set working hours', outlined: true)])])),
        const SizedBox(height: 14), _Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_heading('Services & coverage'), const SizedBox(height: 8), const Text('No service areas selected', style: TextStyle(color: muted)), const SizedBox(height: 14), _action('Edit service coverage', outlined: true)]))];
    }
    if (vendor && subPage != null) {
      final titles = {'services': 'Services & rates', 'earnings': 'Earnings', 'subscriptions': 'Subscriptions', 'application': 'Application status'};
      final descriptions = {'services': 'Submit a rate for admin approval. The approved rate applies to new bookings.', 'earnings': 'Review direct collections and Gumbox settlements.', 'subscriptions': 'Choose your service tier and pay Gumbox for the subscription duration you need.', 'application': 'Review your application and verification status.'};
      return [_pageTitle('VENDOR APP', titles[subPage]!, descriptions[subPage]!), _Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_heading(titles[subPage]!), const SizedBox(height: 12), _empty('Information is not available in this preview.')]))];
    }
    final links = vendor ? [('Services & rates', 'services', Icons.handyman_outlined), ('Earnings', 'earnings', Icons.account_balance_wallet_outlined), ('Subscriptions', 'subscriptions', Icons.star_outline), ('Application status', 'application', Icons.person_outline)] : [('Membership', 'plans', Icons.star_outline), ('Bookings', 'bookings', Icons.assignment_outlined)];
    return [_pageTitle(vendor ? 'VENDOR APP' : 'CUSTOMER APP', vendor ? 'Vendor account' : 'My account', 'Account details'),
      _Panel(child: Column(children: [for (final link in links) ListTile(contentPadding: EdgeInsets.zero, leading: Icon(link.$3, color: leaf), title: Text(link.$1, style: const TextStyle(fontWeight: FontWeight.w700)), trailing: const Icon(Icons.chevron_right), onTap: () => setState(() { if (vendor) { subPage = link.$2; } else { index = link.$2 == 'plans' ? 2 : 1; } })),
        Align(alignment: Alignment.centerLeft, child: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Sign out')))]))];
  }

  Widget _pageTitle(String label, String title, String detail) => Padding(padding: const EdgeInsets.only(bottom: 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(color: leaf, fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w800)), const SizedBox(height: 8), Text(title, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1)), const SizedBox(height: 5), Text(detail, style: const TextStyle(color: muted, height: 1.45))]));
  Widget _heading(String text) => Text(text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -.5));
  Widget _empty(String text) => Container(width: double.infinity, padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: const Color(0xffedf2e7), borderRadius: BorderRadius.circular(14)), child: Text(text, style: const TextStyle(color: muted)));
  Widget _pill(String text, {bool light = false}) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: light ? lime : const Color(0xffe8efe2), borderRadius: BorderRadius.circular(30)), child: Text(text, style: const TextStyle(color: leaf, fontSize: 12, fontWeight: FontWeight.w700)));
  Widget _action(String text, {bool outlined = false}) => outlined ? OutlinedButton(onPressed: () => _unavailable(context, 'This action is not connected.'), child: Text(text)) : FilledButton(onPressed: () => _unavailable(context, 'This action is not connected.'), child: Text(text));

  Widget _hero(String eyebrow, String title, String description) => Container(padding: const EdgeInsets.all(25), decoration: BoxDecoration(color: leaf, borderRadius: BorderRadius.circular(20)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(eyebrow, style: const TextStyle(color: lime, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)), const SizedBox(height: 12), Text(title, style: const TextStyle(color: Colors.white, fontSize: 36, height: 1, fontWeight: FontWeight.w800, letterSpacing: -1.5)), const SizedBox(height: 15), Text(description, style: const TextStyle(color: Color(0xffe4eee0), height: 1.5))]));
}
