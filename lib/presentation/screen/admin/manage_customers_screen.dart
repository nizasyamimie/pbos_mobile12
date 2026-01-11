import 'package:flutter/material.dart';
import '../../../services/customer_service.dart';
import '../../../home/models/user_model.dart';
import 'customer_detail_screen.dart';

class ManageCustomersScreen extends StatelessWidget {
  const ManageCustomersScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final customerService = CustomerService();

    return Scaffold(
      body: StreamBuilder<List<UserModel>>(
        stream: customerService.getAllCustomers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final customers = snapshot.data ?? [];

          if (customers.isEmpty) {
            return const Center(child: Text('No customers found'));
          }

          return ListView.builder(
            itemCount: customers.length,
            itemBuilder: (context, index) {
              final customer = customers[index];
              return ListTile(
                leading: CircleAvatar(
                  child: Text(customer.name[0].toUpperCase()),
                ),
                title: Text(customer.name),
                subtitle: Text(customer.email),
                trailing: customer.isActive
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : const Icon(Icons.cancel, color: Colors.red),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CustomerDetailScreen(
                        customerId: customer.uid,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
