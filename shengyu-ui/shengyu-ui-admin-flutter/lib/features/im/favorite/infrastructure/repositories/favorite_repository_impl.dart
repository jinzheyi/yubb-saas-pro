import 'package:shengyu_ui_admin_im/features/im/favorite/domain/entities/favorite_item.dart';
import 'package:shengyu_ui_admin_im/features/im/favorite/domain/entities/favorite_detail.dart';
import 'package:shengyu_ui_admin_im/features/im/favorite/domain/entities/favorite_page_result.dart';
import 'package:shengyu_ui_admin_im/features/im/favorite/domain/repositories/favorite_repository.dart';
import 'package:shengyu_ui_admin_im/features/im/favorite/infrastructure/datasources/favorite_remote_data_source.dart';

class FavoriteRepositoryImpl implements FavoriteRepository {
  FavoriteRepositoryImpl(this._remoteDataSource);

  final FavoriteRemoteDataSource _remoteDataSource;
  final Map<String, _CachedFavPage> _pageCache = {};
  final Map<String, _CachedFavDetail> _detailCache = {};
  static const Duration _cacheTtl = Duration(seconds: 30);

  @override
  Future<FavoritePageResult> getFavorites({
    String keyword = '',
    String tab = 'default',
    int pageNo = 1,
    int pageSize = 20,
  }) async {
    final canCache = keyword.trim().isEmpty && pageNo == 1;
    final cacheKey = '$tab:$pageSize';
    if (canCache) {
      final cached = _pageCache[cacheKey];
      if (cached != null &&
          DateTime.now().difference(cached.cachedAt) < _cacheTtl) {
        return cached.result;
      }
    }
    final page = await _remoteDataSource.getFavorites(
      keyword: keyword,
      tab: tab,
      pageNo: pageNo,
      pageSize: pageSize,
    );
    final result = FavoritePageResult(
      items: page.items
          .map(
          (item) => FavoriteItem(
            favoriteId: item.favoriteId,
            messageId: item.messageId,
            messageType: item.messageType,
            messagePreview: item.messagePreview,
            messageContent: item.messageContent,
            messageExtra: item.messageExtra,
            messageSnapshot: item.messageSnapshot,
            sendTime: item.sendTime,
            favoriteTime: item.favoriteTime,
            senderId: item.senderId,
            senderNickname: item.senderNickname,
            senderAvatar: item.senderAvatar,
            isSelf: item.isSelf,
          ),
        )
        .toList(growable: false),
      total: page.total,
      hasMore: page.hasMore,
    );
    if (canCache) {
      _pageCache[cacheKey] = _CachedFavPage(result);
    }
    return result;
  }

  @override
  Future<void> removeFavorite(String favoriteId) async {
    await _remoteDataSource.removeFavorite(favoriteId);
    _pageCache.clear();
    _detailCache.remove(favoriteId);
  }

  @override
  Future<FavoriteDetail> getFavoriteDetail(String favoriteId) async {
    final cached = _detailCache[favoriteId];
    if (cached != null &&
        DateTime.now().difference(cached.cachedAt) < _cacheTtl) {
      return cached.detail;
    }
    final detail = await _remoteDataSource.getFavoriteDetail(favoriteId);
    final result = FavoriteDetail(
      favoriteId: detail.favoriteId,
      messageType: detail.messageType,
      messagePreview: detail.messagePreview,
      messageContent: detail.messageContent,
      messageExtra: detail.messageExtra,
      messageSnapshot: detail.messageSnapshot,
      sendTime: detail.sendTime,
      favoriteTime: detail.favoriteTime,
    );
    _detailCache[favoriteId] = _CachedFavDetail(result);
    return result;
  }

  @override
  Future<void> resendFavorite({
    required String favoriteId,
    required String targetChatId,
  }) {
    return _remoteDataSource.resendFavorite(
      favoriteId: favoriteId,
      targetChatId: targetChatId,
    );
  }
}

class _CachedFavPage {
  _CachedFavPage(this.result);
  final FavoritePageResult result;
  final DateTime cachedAt = DateTime.now();
}

class _CachedFavDetail {
  _CachedFavDetail(this.detail);
  final FavoriteDetail detail;
  final DateTime cachedAt = DateTime.now();
}
