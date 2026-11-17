import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';

/// Doctor search with server-side filters and infinite scroll (20 per page).
class DoctorsController extends GetxController {
  final _repo = DoctorRepository();
  final scroll = ScrollController();
  final searchCtrl = TextEditingController();

  late final Rx<DoctorFilter> filter;
  final doctors = <DoctorCard>[].obs;
  final total = 0.obs;
  final loading = true.obs;
  final loadingMore = false.obs;
  final error = RxnString();

  late final String title;
  late final bool focusSearch;
  int _page = 1;
  bool _hasMore = true;
  int _requestId = 0;
  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    final arg = Get.arguments;
    filter = (arg is DoctorFilter ? arg : DoctorFilter()).obs;
    title = Get.parameters['title'] ?? (filter.value.availableNow == true ? 'এখন অনলাইনে' : 'ডাক্তার খুঁজুন');
    focusSearch = Get.parameters['search'] == '1';
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 400) loadMore();
    });
    refreshList();
  }

  Future<void> refreshList() async {
    final id = ++_requestId; // ignore responses from older, superseded requests
    _page = 1;
    _hasMore = true;
    loading.value = true;
    error.value = null;
    try {
      final res = await _repo.list(filter.value, page: 1);
      if (id != _requestId) return;
      doctors.assignAll(res.items);
      total.value = res.total;
      _hasMore = res.hasMore;
    } on ApiException catch (e) {
      if (id == _requestId) error.value = e.message;
    } finally {
      if (id == _requestId) loading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore || loading.value || loadingMore.value) return;
    loadingMore.value = true;
    try {
      final res = await _repo.list(filter.value, page: _page + 1);
      _page++;
      doctors.addAll(res.items);
      _hasMore = res.hasMore;
    } catch (_) {/* silent: user can scroll again */} finally {
      loadingMore.value = false;
    }
  }

  void onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      filter.value = filter.value.copyWith(q: q.trim());
      refreshList();
    });
  }

  void setType(ConsultationType? type) {
    filter.value = type == null ? filter.value.copyWith(clearType: true) : filter.value.copyWith(type: type);
    refreshList();
  }

  void setSort(String sort) {
    filter.value = filter.value.copyWith(sort: sort);
    refreshList();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    scroll.dispose();
    searchCtrl.dispose();
    super.onClose();
  }
}
