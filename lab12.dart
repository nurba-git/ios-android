import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

void main() {
  runApp(const MyApp());
}


abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthSuccess extends AuthState {
  final String username;
  final String email;

  const AuthSuccess(this.username, this.email);

  @override
  List<Object?> get props => [username, email];
}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}


class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(const AuthInitial());

  Future<void> login(String email, String password) async {
    if (state is AuthLoading) return;

    emit(const AuthLoading());

    await Future<void>.delayed(const Duration(seconds: 1));

    if (isClosed) return;

    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedEmail == 'student@narxoz.kz' && password == '123456') {
      emit(AuthSuccess('Narxoz Student', normalizedEmail));
    } else {
      emit(const AuthError('Неверный email или пароль'));
    }
  }
}



class Product extends Equatable {
  final String id;
  final String name;
  final int priceCents;
  final IconData icon;

  const Product({
    required this.id,
    required this.name,
    required this.priceCents,
    required this.icon,
  });

  @override
  List<Object?> get props => [id, name, priceCents, icon];
}

String money(int cents) => '\$${(cents / 100).toStringAsFixed(2)}';

const products = [
  Product(
    id: '1',
    name: 'Наушники',
    priceCents: 4990,
    icon: Icons.headphones,
  ),
  Product(
    id: '2',
    name: 'Клавиатура',
    priceCents: 7990,
    icon: Icons.keyboard,
  ),
  Product(
    id: '3',
    name: 'Мышь',
    priceCents: 2590,
    icon: Icons.mouse,
  ),
  Product(
    id: '4',
    name: 'Монитор',
    priceCents: 19990,
    icon: Icons.monitor,
  ),
];



abstract class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
}

class AddProductEvent extends CartEvent {
  final Product product;

  const AddProductEvent(this.product);

  @override
  List<Object?> get props => [product];
}

class RemoveProductEvent extends CartEvent {
  final String productId;

  const RemoveProductEvent(this.productId);

  @override
  List<Object?> get props => [productId];
}

class ClearCartEvent extends CartEvent {
  const ClearCartEvent();
}



class CartState extends Equatable {
  final List<Product> items;

  CartState({Iterable<Product> items = const []})
      : items = List<Product>.unmodifiable(items);

  int get count => items.length;

  int get totalCents {
    return items.fold<int>(0, (sum, product) => sum + product.priceCents);
  }

  double get totalPrice => totalCents / 100;

  @override
  List<Object?> get props => [items, totalPrice, count];
}


class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc() : super(CartState()) {
    on<AddProductEvent>((event, emit) {
      emit(CartState(items: [...state.items, event.product]));
    });

    on<RemoveProductEvent>((event, emit) {
      final updatedItems = [...state.items];
      final index = updatedItems.indexWhere(
            (product) => product.id == event.productId,
      );

      if (index == -1) return;


      updatedItems.removeAt(index);
      emit(CartState(items: updatedItems));
    });

    on<ClearCartEvent>((event, emit) {
      emit(CartState());
    });
  }
}



class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(create: (_) => AuthCubit()),
        BlocProvider<CartBloc>(create: (_) => CartBloc()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Narxoz Store',
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFFB0183D),
          scaffoldBackgroundColor: const Color(0xFFF7F7FA),
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
          ),
        ),
        home: const LoginScreen(),
      ),
    );
  }
}


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login() {
    if (_formKey.currentState!.validate()) {
      context.read<AuthCubit>().login(
        _emailController.text,
        _passwordController.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Narxoz Store')),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating,
                ),
              );
          } else if (state is AuthSuccess) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();

            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => const CatalogScreen(),
              ),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;

          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        size: 72,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Добро пожаловать!',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Войдите, чтобы открыть каталог',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),
                      TextFormField(
                        controller: _emailController,
                        enabled: !isLoading,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          if (email.isEmpty || !email.contains('@')) {
                            return 'Введите корректный email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        enabled: !isLoading,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Пароль',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        onFieldSubmitted: (_) {
                          if (!isLoading) _login();
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Введите пароль';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      if (isLoading)
                        const Center(child: CircularProgressIndicator())
                      else
                        FilledButton(
                          onPressed: _login,
                          child: const Padding(
                            padding: EdgeInsets.all(14),
                            child: Text('Войти'),
                          ),
                        ),
                      const SizedBox(height: 24),
                      const Text(
                        'Демо-доступ:\nstudent@narxoz.kz / 123456',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}


class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthCubit>().state;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Каталог'),
        actions: [
          BlocBuilder<CartBloc, CartState>(
            builder: (context, state) {
              return IconButton(
                tooltip: 'Корзина: ${state.count}',
                icon: Badge(
                  label: Text('${state.count}'),
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CartScreen(),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (authState is AuthSuccess) ...[
            Text(
              'Привет, ${authState.username}!',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(authState.email),
            const SizedBox(height: 24),
          ],
          for (final product in products)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      product.icon,
                      size: 36,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(money(product.priceCents)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        context.read<CartBloc>().add(
                          AddProductEvent(product),
                        );
                      },
                      child: const Text('Добавить'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}


class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: Text('Корзина (${state.count})'),
            actions: [
              TextButton(
                onPressed: state.items.isEmpty
                    ? null
                    : () {
                  context.read<CartBloc>().add(
                    const ClearCartEvent(),
                  );
                },
                child: const Text('Очистить всё'),
              ),
            ],
          ),
          body: state.items.isEmpty
              ? const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.shopping_cart_outlined,
                  size: 80,
                  color: Colors.grey,
                ),
                SizedBox(height: 16),
                Text('Ваша корзина пуста'),
                SizedBox(height: 8),
                Text('Добавьте товары из каталога'),
              ],
            ),
          )
              : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: state.items.length,
            itemBuilder: (context, index) {
              final product = state.items[index];

              return Card(
                child: ListTile(
                  leading: Icon(product.icon),
                  title: Text(product.name),
                  subtitle: Text(money(product.priceCents)),
                  trailing: IconButton(
                    tooltip: 'Удалить ${product.name}',
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    onPressed: () {
                      context.read<CartBloc>().add(
                        RemoveProductEvent(product.id),
                      );
                    },
                  ),
                ),
              );
            },
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Итого:',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    money(state.totalCents),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}