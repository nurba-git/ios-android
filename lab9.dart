
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';



class Product {
  final int id;
  final String name;
  final double price;
  final String emoji;

  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.emoji,
  });
}

class CartProvider extends ChangeNotifier {
  final List<Product> _cartItems = [];

  List<Product> get cartItems => List.unmodifiable(_cartItems);

  int get itemCount => _cartItems.length;

  double get totalPrice {
    return _cartItems.fold(
      0.0,
          (sum, product) => sum + product.price,
    );
  }

  bool isInCart(Product product) {
    return _cartItems.any(
          (item) => item.id == product.id,
    );
  }

  void toggleCart(Product product) {
    if (isInCart(product)) {
      _cartItems.removeWhere(
            (item) => item.id == product.id,
      );
    } else {
      _cartItems.add(product);
    }

    notifyListeners();
  }

  void removeItem(Product product) {
    _cartItems.removeWhere(
          (item) => item.id == product.id,
    );

    notifyListeners();
  }

  void clearCart() {
    _cartItems.clear();
    notifyListeners();
  }
}

const List<Product> products = [
  Product(
    id: 1,
    name: 'Headphones',
    price: 25000,
    emoji: '🎧',
  ),
  Product(
    id: 2,
    name: 'Smart Watch',
    price: 35000,
    emoji: '⌚',
  ),
  Product(
    id: 3,
    name: 'Keyboard',
    price: 18000,
    emoji: '⌨️',
  ),
  Product(
    id: 4,
    name: 'Gaming Mouse',
    price: 12000,
    emoji: '🖱️',
  ),
  Product(
    id: 5,
    name: 'Camera',
    price: 55000,
    emoji: '📷',
  ),
  Product(
    id: 6,
    name: 'Speaker',
    price: 20000,
    emoji: '🔊',
  ),
];


void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => CartProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Global Shopping Cart',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
        ),
      ),
      home: const CatalogScreen(),
    );
  }
}



class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Product Catalog',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,


        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.shopping_cart,
                  size: 28,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                      const CartScreen(),
                    ),
                  );
                },
              ),

              if (cart.itemCount > 0)
                Positioned(
                  right: 3,
                  top: 3,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 19,
                      minHeight: 19,
                    ),
                    child: Text(
                      '${cart.itemCount}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(width: 8),
        ],
      ),


      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: products.length,
        gridDelegate:
        const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.85,
        ),

        itemBuilder: (context, index) {
          final product = products[index];

          final isAdded = cart.isInCart(product);

          return Card(
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),

            child: Padding(
              padding: const EdgeInsets.all(12),

              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    product.emoji,
                    style: const TextStyle(
                      fontSize: 48,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    product.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    '${product.price.toStringAsFixed(0)} ₸',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.deepPurple,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const Spacer(),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        context
                            .read<CartProvider>()
                            .toggleCart(product);
                      },

                      style: ElevatedButton.styleFrom(
                        backgroundColor: isAdded
                            ? Colors.green
                            : Colors.deepPurple,
                        foregroundColor: Colors.white,
                      ),

                      child: Text(
                        isAdded
                            ? 'Added ✓'
                            : 'Add to Cart',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}


class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Cart',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),

      body: cart.cartItems.isEmpty

          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: 90,
              color: Colors.grey,
            ),

            SizedBox(height: 15),

            Text(
              'Your cart is empty!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            SizedBox(height: 8),

            Text(
              'Add some products from Catalog.',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
          ],
        ),
      )


          : Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: cart.cartItems.length,

              itemBuilder: (context, index) {
                final product =
                cart.cartItems[index];

                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.only(
                    bottom: 10,
                  ),

                  child: ListTile(
                    leading: Text(
                      product.emoji,
                      style: const TextStyle(
                        fontSize: 35,
                      ),
                    ),

                    title: Text(
                      product.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    subtitle: Text(
                      '${product.price.toStringAsFixed(0)} ₸',
                    ),

                    // REMOVE BUTTON
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.delete,
                        color: Colors.red,
                      ),

                      onPressed: () {
                        context
                            .read<CartProvider>()
                            .removeItem(product);
                      },
                    ),
                  ),
                );
              },
            ),
          ),


          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),

            decoration: BoxDecoration(
              color: Colors.deepPurple.shade50,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),

            child: Column(
              children: [

                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total items:',
                      style: TextStyle(
                        fontSize: 17,
                      ),
                    ),

                    Text(
                      '${cart.itemCount}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total price:',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Text(
                      '${cart.totalPrice.toStringAsFixed(0)} ₸',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepPurple,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      context
                          .read<CartProvider>()
                          .clearCart();
                    },

                    icon: const Icon(
                      Icons.delete_sweep,
                    ),

                    label: const Text(
                      'Clear All',
                    ),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
