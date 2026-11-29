import '../../../core/constants/app_config.dart';
import '../../../core/constants/app_roles.dart';
import 'user.dart';

/// Demo credentials shipped with the app so the login screen works offline.
const List<DemoAccount> kStaticDemoAccounts = <DemoAccount>[
  DemoAccount(
    role: AppRole.manager,
    email: 'manager@factoryone.com',
    password: kDemoPassword,
    name: 'Manager',
  ),
  DemoAccount(
    role: AppRole.warehouse_officer,
    email: 'warehouse_officer@factoryone.com',
    password: kDemoPassword,
    name: 'Warehouse Officer',
  ),
  DemoAccount(
    role: AppRole.sales_officer,
    email: 'sales_officer@factoryone.com',
    password: kDemoPassword,
    name: 'Sales Officer',
  ),
  DemoAccount(
    role: AppRole.admin,
    email: 'admin@factoryone.com',
    password: kDemoPassword,
    name: 'Admin',
  ),
];
