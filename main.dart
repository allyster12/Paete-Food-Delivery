import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const red = Color(0xFFC62828);
const ink = Color(0xFF252525);
const cream = Color(0xFFFFF8F2);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  final configured = url.isNotEmpty && anonKey.isNotEmpty;
  if (configured) {
    await Supabase.initialize(url: url, anonKey: anonKey);
  }
  runApp(PaeteFoodApp(supabaseConfigured: configured));
}

class PaeteFoodApp extends StatelessWidget {
  const PaeteFoodApp({super.key, required this.supabaseConfigured});
  final bool supabaseConfigured;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Paete Food Delivery',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: cream,
          colorScheme: ColorScheme.fromSeed(seedColor: red, primary: red),
          appBarTheme: const AppBarTheme(
            backgroundColor: red,
            foregroundColor: Colors.white,
            centerTitle: false,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        home: supabaseConfigured
            ? const AuthGate()
            : const SetupScreen(),
      );
}

class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Paete Food Delivery')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.delivery_dining, size: 64, color: red),
              const SizedBox(height: 18),
              const Text('Your town. Your food. Delivered.',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              const Text(
                'Starter app is ready. Connect your Supabase project to enable real accounts and shared order data.',
                style: TextStyle(fontSize: 16, height: 1.4, color: ink),
              ),
              const SizedBox(height: 22),
              const _InfoTile(
                icon: Icons.location_on_outlined,
                title: 'Initial service area',
                subtitle: 'Paete, Pakil, Pangil and nearby towns',
              ),
              const _InfoTile(
                icon: Icons.payments_outlined,
                title: 'Payment methods',
                subtitle: 'Cash on Delivery and direct-to-seller GCash',
              ),
              const _InfoTile(
                icon: Icons.people_outline,
                title: 'One app, three roles',
                subtitle: 'Customer, Seller and Rider',
              ),
              const Spacer(),
              const Text(
                'Setup required: see README.md and run the SQL migration in Supabase.',
                style: TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;
    return session == null ? const LoginScreen() : const RoleHome();
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool creating = false;
  bool busy = false;
  String? error;

  Future<void> submit() async {
    setState(() { busy = true; error = null; });
    try {
      final auth = Supabase.instance.client.auth;
      if (creating) {
        await auth.signUp(email: email.text.trim(), password: password.text);
      } else {
        await auth.signInWithPassword(
            email: email.text.trim(), password: password.text);
      }
      if (mounted) {
        Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const RoleHome()));
      }
    } on AuthException catch (e) {
      setState(() => error = e.message);
    } catch (e) {
      setState(() => error = 'Unable to sign in. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Paete Food Delivery')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.delivery_dining, color: red, size: 72),
            const Text('Welcome!', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            TextField(controller: email, keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextField(controller: password, obscureText: true,
                decoration: const InputDecoration(labelText: 'Password')),
            if (error != null) Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(error!, style: const TextStyle(color: red)),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: busy ? null : submit,
              child: Text(busy ? 'Please wait...' : creating ? 'Create account' : 'Log in'),
            ),
            TextButton(
              onPressed: () => setState(() => creating = !creating),
              child: Text(creating ? 'Already registered? Log in' : 'Create a new account'),
            ),
          ],
        ),
      );
}

class RoleHome extends StatefulWidget {
  const RoleHome({super.key});
  @override
  State<RoleHome> createState() => _RoleHomeState();
}

class _RoleHomeState extends State<RoleHome> {
  String role = 'Customer';

  Future<void> logout() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final pages = {
      'Customer': const CustomerView(),
      'Seller': const SellerView(),
      'Rider': const RiderView(),
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('PAETE FOOD DELIVERY',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5)),
        actions: [
          IconButton(onPressed: logout, icon: const Icon(Icons.logout),
              tooltip: 'Log out'),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: red,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: const Text('Your town. Your food. Delivered.',
                style: TextStyle(color: Colors.white70)),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Customer', label: Text('Customer'), icon: Icon(Icons.person)),
                ButtonSegment(value: 'Seller', label: Text('Seller'), icon: Icon(Icons.store)),
                ButtonSegment(value: 'Rider', label: Text('Rider'), icon: Icon(Icons.delivery_dining)),
              ],
              selected: {role},
              onSelectionChanged: (v) => setState(() => role = v.first),
            ),
          ),
          Expanded(child: pages[role]!),
        ],
      ),
    );
  }
}

class CustomerView extends StatelessWidget {
  const CustomerView({super.key});
  static const stores = [
    ('Kape ni Bulik', 'Cafe • Paete', 'Popular drinks and snacks'),
    ('Sample Silog House', 'Filipino • Paete', 'Silog meals and rice bowls'),
    ('Sample Pizza & Pasta', 'Pizza • Pakil', 'Pizza, pasta and sides'),
  ];

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          const Text('What are you craving today?',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          const TextField(
            decoration: InputDecoration(
              hintText: 'Search food or restaurant',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 18),
          const Text('Restaurants near you',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final s in stores)
            Card(
              color: Colors.white,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: red.withValues(alpha: .1),
                  child: const Icon(Icons.restaurant, color: red),
                ),
                title: Text(s.$1, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${s.$2}\n${s.$3}'),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Connect menu and ordering in the next build.'))),
              ),
            ),
          const SizedBox(height: 12),
          const _InfoTile(icon: Icons.location_on, title: 'Delivery area',
              subtitle: 'Paete • Pakil • Pangil • Nearby towns'),
        ],
      );
}

class SellerView extends StatelessWidget {
  const SellerView({super.key});
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Text('Seller dashboard', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          _InfoTile(icon: Icons.receipt_long, title: 'Incoming orders', subtitle: 'New customer orders will appear here.'),
          _InfoTile(icon: Icons.restaurant_menu, title: 'Manage menu', subtitle: 'Add food, photos, prices and availability.'),
          _InfoTile(icon: Icons.account_balance_wallet, title: 'GCash details', subtitle: 'Set your own GCash name, number and QR code.'),
          _InfoTile(icon: Icons.two_wheeler, title: 'Delivery assignment', subtitle: 'Use your own rider or request a platform rider.'),
          SizedBox(height: 12),
          Text('Seller tools are UI placeholders until the database workflow is connected.',
              style: TextStyle(color: Colors.black54)),
        ],
      );
}

class RiderView extends StatelessWidget {
  const RiderView({super.key});
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Text('Rider dashboard', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          _InfoTile(icon: Icons.toggle_on, title: 'Availability', subtitle: 'Go online to receive delivery requests.'),
          _InfoTile(icon: Icons.local_shipping_outlined, title: 'Available deliveries', subtitle: 'Nearby platform delivery requests will appear here.'),
          _InfoTile(icon: Icons.map_outlined, title: 'Pickup and drop-off', subtitle: 'Store and customer directions.'),
          _InfoTile(icon: Icons.payments_outlined, title: 'Earnings', subtitle: 'Track completed deliveries and daily earnings.'),
          SizedBox(height: 12),
          Text('Rider tools are UI placeholders until GPS and dispatch are connected.',
              style: TextStyle(color: Colors.black54)),
        ],
      );
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Card(
        color: Colors.white,
        child: ListTile(
          leading: Icon(icon, color: red, size: 28),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(subtitle),
        ),
      );
}
