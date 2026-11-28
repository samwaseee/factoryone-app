import 'package:get/get.dart';

import '../controllers/collections_controller.dart';
import '../repositories/collection_repository.dart';

class CollectionBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CollectionRepository>(() => CollectionRepository());
    Get.lazyPut<CollectionsController>(() => CollectionsController());
  }
}
