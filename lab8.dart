
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class Product {
  final int id;
  final String title;
  final String category;
  final double rating;
  final double price;
  final String icon;

  Product({
    required this.id,
    required this.title,
    required this.category,
    required this.rating,
    required this.price,
    required this.icon,
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Catalog',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const CatalogScreen(),
    );
  }
}

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  bool isGrid = false;
  int nextId = 10;

  final List<Product> initialProducts = [
    Product(id: 1, title: 'Classic Glasses', category: 'Accessories', rating: 4.8, price: 25, icon: '👓'),
    Product(id: 2, title: 'Smart Watch', category: 'Electronics', rating: 4.9, price: 80, icon: '⌚'),
    Product(id: 3, title: 'Baseball Cap', category: 'Fashion', rating: 4.5, price: 15, icon: '🧢'),
    Product(id: 4, title: 'Keychain', category: 'Accessories', rating: 4.3, price: 5, icon: '🔑'),
    Product(id: 5, title: 'Backpack', category: 'Bags', rating: 4.7, price: 40, icon: '🎒'),
    Product(id: 6, title: 'Headphones', category: 'Electronics', rating: 4.9, price: 55, icon: '🎧'),
    Product(id: 7, title: 'Sneakers', category: 'Shoes', rating: 4.6, price: 65, icon: '👟'),
    Product(id: 8, title: 'Wallet', category: 'Accessories', rating: 4.4, price: 20, icon: '👛'),
    Product(id: 9, title: 'Camera', category: 'Electronics', rating: 4.8, price: 120, icon: '📷'),
  ];

  late List<Product> products;

  @override
  void initState() {
    super.initState();
    products = List.from(initialProducts);
  }


  Future<void> refreshProducts() async {
    await Future.delayed(const Duration(milliseconds: 1500));

    setState(() {
      products.insert(
        0,
        Product(
          id: nextId++,
          title: 'New Accessory',
          category: 'New Arrival',
          rating: 4.9,
          price: 35,
          icon: '🎁',
        ),
      );
    });
  }


  void deleteProduct(Product product, int index) {
    setState(() {
      products.remove(product);
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.title} deleted'),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            setState(() {
              products.insert(
                index.clamp(0, products.length),
                product,
              );
            });
          },
        ),
      ),
    );
  }

  // Reset Catalog
  void resetCatalog() {
    setState(() {
      products = List.from(initialProducts);
    });
  }


  Widget productListItem(Product product) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.blue.shade50,
        child: Text(
          product.icon,
          style: const TextStyle(fontSize: 25),
        ),
      ),
      title: Text(
        product.title,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(product.category),
          Row(
            children: [
              const Icon(Icons.star, color: Colors.amber, size: 16),
              Text('${product.rating}'),
            ],
          ),
        ],
      ),
      trailing: Text(
        '\$${product.price}',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
    );
  }


  Widget productGridItem(Product product) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(product.icon, style: const TextStyle(fontSize: 45)),
            const SizedBox(height: 10),
            Text(
              product.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 5),
            Text(product.category),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 17),
                Text('${product.rating}'),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '\$${product.price}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Swipe to Delete
  Widget dismissibleProduct(Product product, int index) {
    return Dismissible(
      key: ValueKey(product.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.delete,
          color: Colors.white,
          size: 30,
        ),
      ),
      onDismissed: (direction) {
        deleteProduct(product, index);
      },
      child: isGrid
          ? productGridItem(product)
          : productListItem(product),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Smart Catalog',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(isGrid ? Icons.view_list : Icons.grid_view),
            tooltip: isGrid ? 'List View' : 'Grid View',
            onPressed: () {
              setState(() {
                isGrid = !isGrid;
              });
            },
          ),
        ],
      ),

      body: products.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 80,
              color: Colors.grey,
            ),
            const SizedBox(height: 15),
            const Text(
              'Catalog is Empty',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            ElevatedButton(
              onPressed: resetCatalog,
              child: const Text('Reset Catalog'),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: refreshProducts,
        child: isGrid
            ? GridView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            return dismissibleProduct(products[index], index);
          },
        )
            : ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: products.length,
          separatorBuilder: (context, index) =>
          const Divider(height: 1),
          itemBuilder: (context, index) {
            return dismissibleProduct(products[index], index);
          },
        ),
      ),
    );
  }
}
