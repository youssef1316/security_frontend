import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/announcement_remote_data_source.dart';
import 'data/repositories/announcement_repository_impl.dart';
import 'data/repositories/global_announcement_admin_repository_impl.dart';
import 'data/repositories/offering_announcement_repository_impl.dart';
import 'domain/repositories/announcement_repository.dart';
import 'domain/repositories/global_announcement_admin_repository.dart';
import 'domain/repositories/offering_announcement_repository.dart';
import 'domain/usecases/create_global_announcement.dart';
import 'domain/usecases/create_offering_announcement.dart';
import 'domain/usecases/delete_global_announcement.dart';
import 'domain/usecases/delete_offering_announcement.dart';
import 'domain/usecases/list_global_announcements.dart';
import 'domain/usecases/list_offering_announcements.dart';

part 'announcements_providers.g.dart';

@riverpod
AnnouncementRemoteDataSource announcementRemoteDataSource(Ref ref) =>
    AnnouncementRemoteDataSource(ref.watch(dioProvider));

@riverpod
AnnouncementRepository announcementRepository(Ref ref) =>
    AnnouncementRepositoryImpl(ref.watch(announcementRemoteDataSourceProvider));

@riverpod
ListGlobalAnnouncements listGlobalAnnouncements(Ref ref) =>
    ListGlobalAnnouncements(ref.watch(announcementRepositoryProvider));

@riverpod
OfferingAnnouncementRepository offeringAnnouncementRepository(Ref ref) =>
    OfferingAnnouncementRepositoryImpl(
      ref.watch(announcementRemoteDataSourceProvider),
    );

@riverpod
ListOfferingAnnouncements listOfferingAnnouncements(Ref ref) =>
    ListOfferingAnnouncements(
      ref.watch(offeringAnnouncementRepositoryProvider),
    );

@riverpod
CreateOfferingAnnouncement createOfferingAnnouncement(Ref ref) =>
    CreateOfferingAnnouncement(
      ref.watch(offeringAnnouncementRepositoryProvider),
    );

@riverpod
DeleteOfferingAnnouncement deleteOfferingAnnouncement(Ref ref) =>
    DeleteOfferingAnnouncement(
      ref.watch(offeringAnnouncementRepositoryProvider),
    );

@riverpod
GlobalAnnouncementAdminRepository globalAnnouncementAdminRepository(Ref ref) =>
    GlobalAnnouncementAdminRepositoryImpl(
      ref.watch(announcementRemoteDataSourceProvider),
    );

@riverpod
CreateGlobalAnnouncement createGlobalAnnouncement(Ref ref) =>
    CreateGlobalAnnouncement(
      ref.watch(globalAnnouncementAdminRepositoryProvider),
    );

@riverpod
DeleteGlobalAnnouncement deleteGlobalAnnouncement(Ref ref) =>
    DeleteGlobalAnnouncement(
      ref.watch(globalAnnouncementAdminRepositoryProvider),
    );
